# Security Policy / 安全策略

## Reporting / 报告问题

Please report vulnerabilities through GitHub Security Advisories. Do not include passwords, private keys, API keys, AutoDL tokens, complete connection config files, or live server addresses in public issues.

请通过 GitHub Security Advisories 报告漏洞。不要在公开 Issue 中提交密码、私钥、API Key、AutoDL Token、完整连接配置或仍在使用的服务器地址。

## Credential boundary / 凭据边界

This project accepts private-key **paths**, never private-key contents. Generated configuration contains connection metadata only and must remain outside version control.

本项目只接受私钥**路径**，不接受私钥内容。生成的配置只包含连接元数据，并且不得提交到版本控制。

