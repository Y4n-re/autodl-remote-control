# Contributing / 参与贡献

Keep changes small, focused, and compatible with Windows PowerShell 5.1 and PowerShell 7 when practical.

提交应保持小而精准，并尽可能同时兼容 Windows PowerShell 5.1 与 PowerShell 7。

Before opening a pull request:

1. Do not add credentials or real AutoDL connection details.
2. Run `tests\Test-AutodlCodex.ps1`.
3. Confirm `scripts\autodl_codex.ps1` has zero PowerShell parser errors.
4. Document any new external side effect and require explicit authorization for destructive behavior.

