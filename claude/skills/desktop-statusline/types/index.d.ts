export type Meter = { percent: number | null; resetsAt: string | null }

export type Line = {
  branch: string
  context: Meter
  session: Meter
  week: Meter
  /** When these figures were read: the reset countdowns count from here. */
  at: number
}

declare module 'claude-code' {
  interface PluginState {
    'desktop-statusline': { line: Line | null }
  }
}
