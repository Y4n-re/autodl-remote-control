# AutoDL Remote Control for Codex

[中文](#中文) | [English](#english)

## 中文

一个面向普通研究人员的 AutoDL–Codex 远程控制 Skill：在不暴露敏感凭据的前提下，让 Codex 自动、安全、可靠地使用按需租用的云端 GPU。

你不需要先成为 SSH 或运维专家，也不需要购买昂贵的 GPU 工作站。提供 AutoDL 控制台中的 SSH 命令和本地私钥**路径**后，Codex 可以在你的明确授权范围内配置连接、检查环境、传输项目、运行实验、获取结果并进入交互式远端会话。

### 核心优势

- **面向普通研究人员**：让缺少本地大算力的个人研究者也能使用云端 GPU。
- **授权后自动接管**：统一完成连接配置、环境检查、上传、下载、远程运行和交互连接。
- **隐私优先**：不要求粘贴密码、私钥内容、API Key 或 AutoDL Token。
- **安全可控**：配置 SSH alias、安装依赖和执行危险操作前需要明确授权。
- **高效可靠**：提供确定性的 PowerShell 工具、失败退出检查，以及 SSH、GPU、Python 和工作目录验证。
- **经济实用**：直接利用已有的按需 AutoDL 实例，减少本地硬件投入和无效租用时间。
- **Windows 优先**：针对 Windows PowerShell 与 AutoDL 非标准 SSH 端口设计。

### 功能

`setup`、`show`、`test`、`push`、`pull`、`run`、`connect` 和 `codex`。

### 安装

把本仓库克隆到 Codex Skill 目录：

```powershell
git clone https://github.com/Y4n-re/autodl-remote-control.git "$HOME\.codex\skills\autodl-remote-control"
```

重启 Codex，然后在项目目录中调用：

```text
$autodl-remote-control 帮我连接已有的 AutoDL 实例并先做只读环境检查
```

也可以直接运行脚本：

```powershell
$tool = "$HOME\.codex\skills\autodl-remote-control\scripts\autodl_codex.ps1"

powershell -ExecutionPolicy Bypass -File $tool setup `
  -SshCommand "ssh -p 48332 root@region-3.autodl.com" `
  -KeyPath "$HOME\.ssh\autodl_id_rsa" `
  -RemoteDir "/root/autodl-tmp/my-project"

powershell -ExecutionPolicy Bypass -File $tool test
powershell -ExecutionPolicy Bypass -File $tool push
powershell -ExecutionPolicy Bypass -File $tool run -Command "python train.py"
```

`setup` 默认只写当前项目中的 `autodl.config.json`。只有明确添加 `-WriteSshConfig` 时，才会修改 `~/.ssh/config`。

### 重要说明

- `push` 是覆盖式上传，不是镜像同步；它不会删除远端旧文件。
- 本工具不会创建、停止或删除 AutoDL 实例，也不会调用 AutoDL 账户 API。
- `autodl.config.json` 包含主机信息和本地私钥路径，但不包含私钥内容；不要提交到 Git。
- 长时间训练请使用 `tmux` 或 `screen`。
- 本项目与 AutoDL、OpenAI 无官方隶属或背书关系。

## English

A Windows-first AutoDL remote-control skill for researchers without powerful local compute. It lets Codex safely operate an existing, on-demand AutoDL GPU instance without exposing sensitive credentials.

You do not need to own an expensive GPU workstation or become an SSH expert. After you provide the SSH command shown by AutoDL and the **local path** to your private key, Codex can configure the connection, inspect the environment, transfer a project, run experiments, retrieve results, and open an interactive session within the scope you explicitly authorize.

### Why use it?

- **Built for researchers** without access to powerful local GPUs.
- **Authorized automation** for setup, checks, uploads, downloads, commands, and interactive sessions.
- **Privacy first**: never paste passwords, private-key contents, API keys, or AutoDL tokens.
- **Controlled side effects**: SSH config changes, dependency installation, and dangerous commands require explicit approval.
- **Efficient and reliable**: deterministic PowerShell commands, native exit-code checks, and SSH/GPU/Python/path validation.
- **Cost-conscious**: use an existing on-demand GPU instead of purchasing local hardware, while reducing wasted rental time.
- **Windows first**: designed around PowerShell and AutoDL's non-standard SSH ports.

### Installation

```powershell
git clone https://github.com/Y4n-re/autodl-remote-control.git "$HOME\.codex\skills\autodl-remote-control"
```

Restart Codex and invoke:

```text
$autodl-remote-control Connect my existing AutoDL instance and run read-only environment checks first.
```

See the Chinese quick-start commands above; the command names and parameters are language-independent.

### Security boundaries

- This project does not create, stop, or delete AutoDL instances and does not access the AutoDL account API.
- `push` is an overlay upload, not a mirror sync, and never deletes stale remote files.
- Keep the generated `autodl.config.json` out of Git.
- Use `tmux` or `screen` for long-running jobs.
- This is an independent community project and is not affiliated with or endorsed by AutoDL or OpenAI.

## Requirements

- Windows PowerShell 5.1 or PowerShell 7+
- Windows OpenSSH client (`ssh` and `scp` on `PATH`)
- A running AutoDL instance with authorized SSH access
- A local SSH private-key file

## License

[MIT](LICENSE) © 2026 Y4n-re

