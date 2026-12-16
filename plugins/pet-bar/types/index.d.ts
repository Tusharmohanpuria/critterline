/** A status line drawn right after a pet change, shown until Claude Code has a newer one than `instead`. */
export type Fresh = { instead: string; text: string }

declare module 'claude-code' {
  interface PluginState {
    'pet-bar': { fresh: Fresh | null }
  }
}
