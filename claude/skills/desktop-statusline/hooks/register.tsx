import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register } from 'claude-code'

import type { Line, Meter } from '../types'

// The desktop twin of ~/.claude/statusline.sh. The terminal keeps the script,
// so this draws everywhere except there.

const line = atom({ plugin: 'desktop-statusline', key: 'line' } as const, null)

const WIDTH = 80
const HEIGHT = 6

const tone = (percent: number) =>
  percent < 50 ? 'text-success' : percent < 80 ? 'text-warning' : 'text-danger'

// An Svg is drawn as an image and can't see the theme, so these are mid-tones
// that read on light and dark alike.
const fillColor = (percent: number) =>
  percent < 50 ? '#3fa66a' : percent < 80 ? '#d19a2e' : '#d9544d'

const bar = (percent: number | null) => {
  const clamped = Math.max(0, Math.min(100, percent ?? 0))
  // Never narrower than it is tall, so a small fill is still a round dot.
  const filled = clamped && Math.max(HEIGHT, (clamped / 100) * WIDTH)
  const rect = (width: number, paint: string) =>
    `<rect width="${width}" height="${HEIGHT}" rx="${HEIGHT / 2}" ${paint}/>`

  return (
    `<svg xmlns="http://www.w3.org/2000/svg" width="${WIDTH}" height="${HEIGHT}">` +
    rect(WIDTH, 'fill="#888888" fill-opacity="0.28"') +
    (filled ? rect(filled, `fill="${fillColor(clamped)}"`) : '') +
    '</svg>'
  )
}

const countdown = (resetsAt: string | null, now: number, isWeekly: boolean) => {
  if (!resetsAt) {
    return ''
  }

  const seconds = Math.max(0, Math.floor((Date.parse(resetsAt) - now) / 1000))
  const days = Math.floor(seconds / 86400)
  const hours = Math.floor((seconds % 86400) / 3600)
  const minutes = Math.floor((seconds % 3600) / 60)
  const pad = (n: number) => String(n).padStart(2, '0')

  if (isWeekly && days) {
    return `${days}d${pad(hours)}h`
  }

  return seconds >= 3600
    ? `${Math.floor(seconds / 3600)}h${pad(minutes)}m`
    : `${minutes}m`
}

async function refresh($: EngineInterface) {
  const [cwd, usage, at] = await Promise.all([
    $.session.cwd(),
    $.session.usage(),
    $.clock.now(),
  ])

  let branch = ''

  try {
    const git = await $.process.run(['git', '-C', cwd, 'branch', '--show-current'], {
      timeoutMs: 1000,
    })
    branch = git.exitCode === 0 ? git.stdout.trim() : ''
  } catch {
    // No git here: the line goes without a branch.
  }

  const meter = (kind: string): Meter => {
    const window = usage.rateLimits.find(limit => limit.kind === kind)

    return {
      percent: window?.percentUsed ?? null,
      resetsAt: window?.resetsAt ?? null,
    }
  }

  const next: Line = {
    branch,
    context: { percent: usage.context.percent ?? null, resetsAt: null },
    session: meter('five_hour'),
    week: meter('seven_day'),
    at,
  }

  await update($, line, () => next)
}

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    const result = await next(e)
    await refresh($)
    // Keeps the countdowns and the branch current while the session sits idle.
    $.clock.every(60_000, () => void refresh($))

    return result
  })

  on('session.measure', async ($, e, next) => {
    await refresh($)

    return next(e)
  })

  on('turn.complete', async ($, e, next) => {
    await refresh($)

    return next(e)
  })

  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    const now = await read($, line)

    if (e.surface === 'terminal' || e.props.hasSurvey || now === null) {
      return next(e)
    }

    const { Box, Svg, Text } = $.ui.resolve(e)

    const part = (label: string, meter: Meter, isWeekly = false) => {
      const percent = meter.percent === null ? null : Math.round(meter.percent)
      const reset = countdown(meter.resetsAt, now.at, isWeekly)

      return (
        <Box flexDirection="row" alignItems="center" columnGap={1}>
          <Text size="footnote" dimColor>
            {label}
          </Text>
          <Svg
            source={bar(meter.percent)}
            alt={`${label} ${percent === null ? 'no reading' : `${percent}% used`}`}
            width={WIDTH}
            height={HEIGHT}
          />
          {meter.percent === null ? (
            <Text size="footnote" dimColor>
              --
            </Text>
          ) : (
            <Text size="footnote" tabular color={tone(meter.percent)}>
              {percent}%
            </Text>
          )}
          {reset ? (
            <Text size="footnote" tabular dimColor>
              · {reset}
            </Text>
          ) : null}
        </Box>
      )
    }

    return (
      <Box flexDirection="row" flexWrap="wrap" alignItems="center" columnGap={3}>
        {part('C', now.context)}
        {part('S', now.session)}
        {part('W', now.week, true)}
        {now.branch ? (
          <Text size="footnote" dimColor>
            ({now.branch})
          </Text>
        ) : null}
      </Box>
    )
  })
}
