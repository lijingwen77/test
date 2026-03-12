# 🦞 龙虾备份 - OpenClaw 完整备份

> OpenClaw 自动备份系统 - 每天凌晨 1 点自动备份到 GitHub

---

## 📦 备份内容

本仓库包含 OpenClaw 的完整配置备份：

| 文件/目录 | 说明 | 重要性 |
|-----------|------|--------|
| `openclaw-backup-*.tar.gz` | 备份压缩包 | ⭐⭐⭐ |
| `恢复指南.md` | 恢复操作说明 | ⭐⭐⭐ |

---

## 🔄 恢复方法

### 一键恢复

1. 下载最新备份文件
2. 下载恢复脚本
3. 执行：`bash restore-openclaw.sh openclaw-backup-*.tar.gz`

### 手动恢复

1. 安装 OpenClaw
2. 停止服务
3. 解压备份
4. 复制文件
5. 配置 API Keys
6. 启动服务

---

## ⏰ 自动备份

- **频率：** 每天 1 次
- **时间：** 凌晨 1:00 (Asia/Shanghai)
- **保留：** 最近 7 天

---

## ⚠️ 注意事项

1. **私有仓库** - 包含敏感配置，必须设为私有
2. **API Keys** - 恢复后请检查并更新
3. **Git 凭证** - 使用 Personal Access Token

---

## 📚 相关资源

- OpenClaw 文档：https://docs.openclaw.ai
- DashScope：https://dashscope.console.aliyun.com/
- 钉钉开放平台：https://open.dingtalk.com/

---

**🦞 备份计划 - 让数据安全无忧！**
