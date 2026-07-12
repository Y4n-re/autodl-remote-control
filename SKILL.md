---
name: autodl-remote-control
description: Safely configure and operate an existing AutoDL GPU instance from Codex over SSH. Use when a researcher wants Codex to parse an AutoDL SSH command, keep project-local connection metadata, test GPU and Python availability, upload or download project files, run remote commands, open an interactive shell, or start a remote Codex CLI session from Windows PowerShell without exposing passwords, private-key contents, API keys, or AutoDL tokens.
---

# AutoDL Remote Control

Use `scripts/autodl_codex.ps1` for the deterministic Windows workflow. Treat the AutoDL instance as user-controlled external infrastructure and obtain explicit approval before destructive commands, dependency installation, or other material remote changes.

## Safety contract

- Never request, print, store, or repeat passwords, private-key contents, API keys, or AutoDL tokens.
- Accept only non-secret connection metadata: the AutoDL SSH command, a local private-key path, and project paths.
- Run `test` before uploads, training, or environment changes.
- Keep `autodl.config.json` project-local and ignored by Git.
- Write `~/.ssh/config` only when the user explicitly requests it with `-WriteSshConfig`.
- Explain that `push` overlays files and does not delete stale remote files.
- Prefer `tmux` or `screen` for long jobs that must survive disconnection.

## Workflow

1. Confirm that the user already has a running AutoDL instance and authorized access.
2. Run `setup` from the local project directory. Do not ask the user to paste secrets.
3. Run `test` and report SSH, remote-directory, GPU, and Python results.
4. Use `push`, `pull`, or `run` only for the requested project operation.
5. Use `connect` for an interactive shell or `codex` when Codex CLI already exists remotely.

## Commands

```powershell
$tool = "$HOME\.codex\skills\autodl-remote-control\scripts\autodl_codex.ps1"

powershell -ExecutionPolicy Bypass -File $tool setup `
  -SshCommand "ssh -p 48332 root@region-3.autodl.com" `
  -KeyPath "$HOME\.ssh\autodl_id_rsa" `
  -RemoteDir "/root/autodl-tmp/codex-workspace"

powershell -ExecutionPolicy Bypass -File $tool test
powershell -ExecutionPolicy Bypass -File $tool push
powershell -ExecutionPolicy Bypass -File $tool run -Command "python train.py"
powershell -ExecutionPolicy Bypass -File $tool pull -RemotePath "/root/autodl-tmp/codex-workspace/output.png"
powershell -ExecutionPolicy Bypass -File $tool connect
powershell -ExecutionPolicy Bypass -File $tool codex
```

Add `-WriteSshConfig` to `setup` only when the user explicitly wants an SSH alias added to `~/.ssh/config`.

## Failure handling

Stop on every non-zero `ssh` or `scp` exit code. If a command fails, report the failed operation without exposing configuration secrets. Do not automatically retry destructive or billable work.

