import { expect, test } from 'claude-code/testing'

const BAND = {
  plugin: 'desktop-statusline',
  component: 'AbovePrompt',
  props: {
    hasSurvey: false,
    isCollapsed: false,
    isWorking: false,
    maxRows: 10,
    bodyColumns: 100,
    scroll: { offset: 0, bodyRows: 9 },
    view: {},
  },
} as const

test('draws the CLI status line on desktop, not in the terminal', async ($, on) => {
  const now = Date.parse('2026-11-28T12:00:00Z')

  on('session.start', (_, e) => ({ cwd: e.cwd }))
  on('session.cwd', () => ({ value: '/Users/me/projects/lyfe' }))
  on('session.usage', () => ({
    value: {
      startedAt: now,
      context: { window: 200000, percent: 23 },
      rateLimits: [
        { kind: 'five_hour', percentUsed: 61.5, resetsAt: '2026-11-28T14:05:00Z' },
        { kind: 'seven_day', percentUsed: 84, resetsAt: '2026-12-01T15:00:00Z' },
      ],
    },
  }))
  on('clock.now', () => ({ value: now }))
  on('clock.every', () => ({ value: undefined }))
  on('process.run', () => ({
    value: {
      exitCode: 0,
      stdout: 'main\n',
      stderr: '',
      isStdoutTruncated: false,
      isStderrTruncated: false,
    },
  }))
  on('ui.render', ($, e) => {
    const { Text } = $.ui.resolve(e)

    return <Text>engine</Text>
  })

  await $.session.start({ cwd: '/', surface: 'desktop', isInteractive: true })

  const desktop = await $.ui.mount({ ...BAND, surface: 'desktop' })
  const text = (await desktop.findAll({ type: 'Text' })).map(t => t.text).join('\n')

  expect(text).toContain('(main)')
  expect(text).not.toContain('projects/lyfe')
  expect(text).toContain('23%')
  expect(text).toContain('· 2h05m')
  expect(text).toContain('· 3d03h')

  const bars = await desktop.findAll({ type: 'Svg' })
  expect(bars.length).toBe(3)
  await desktop.unmount()

  const terminal = await $.ui.mount({ ...BAND, surface: 'terminal' })
  expect((await terminal.find({ type: 'Text' }))?.text).toBe('engine')
  await terminal.unmount()
})
