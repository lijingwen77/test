#!/bin/bash
#
# 🦞 OpenClaw 一键恢复脚本
# 用于在新电脑上快速恢复 OpenClaw 配置和数据
#
# 用法：bash restore-openclaw.sh [备份文件路径]
#

set -e

# ============ 颜色定义 ============
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# ============ 函数定义 ============

log_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_error() {
    echo -e "${RED}❌ $1${NC}"
}

pause_for_user() {
    echo ""
    read -p "按回车键继续..." -n 1 -r
    echo ""
}

check_command() {
    if ! command -v "$1" &> /dev/null; then
        log_error "缺少必要命令：$1"
        log_info "请先安装：$2"
        return 1
    fi
    return 0
}

# ============ 开始恢复 ============

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🦞 OpenClaw 一键恢复脚本"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ============ 步骤 1: 检查前置条件 ============
log_info "步骤 1/8: 检查前置条件..."
echo ""

# 检查是否以正确用户运行
if [ "$EUID" -eq 0 ]; then
    log_warning "不建议使用 root 用户运行，可能导致权限问题"
    log_info "建议使用普通用户运行，需要时再使用 sudo"
    pause_for_user
fi

# 检查必要命令
MISSING_CMDS=0

if ! check_command "tar" "apt install tar (Debian/Ubuntu) 或 yum install tar (CentOS)"; then
    MISSING_CMDS=1
fi

if ! check_command "curl" "apt install curl 或 yum install curl"; then
    MISSING_CMDS=1
fi

if [ $MISSING_CMDS -eq 1 ]; then
    log_error "缺少必要命令，请先安装后重新运行此脚本"
    exit 1
fi

log_success "前置条件检查通过"
echo ""

# ============ 步骤 2: 选择备份文件 ============
log_info "步骤 2/8: 选择备份文件..."
echo ""

BACKUP_FILE="$1"

if [ -z "$BACKUP_FILE" ]; then
    # 自动查找最近的备份
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    BACKUP_DIR="$SCRIPT_DIR"
    
    # 查找备份文件
    BACKUP_FILES=($(find "$BACKUP_DIR" -name "openclaw-backup-*.tar.gz" -type f 2>/dev/null | sort -r))
    
    if [ ${#BACKUP_FILES[@]} -eq 0 ]; then
        log_error "未找到备份文件 (openclaw-backup-*.tar.gz)"
        log_info "请将备份文件放在脚本同一目录，或指定路径："
        echo "  bash $0 /path/to/openclaw-backup-*.tar.gz"
        exit 1
    fi
    
    echo "找到以下备份文件："
    for i in "${!BACKUP_FILES[@]}"; do
        echo "  $((i+1)). ${BACKUP_FILES[$i]}"
    done
    
    echo ""
    read -p "请选择备份文件编号 (默认: 1): " -n 1 REPLY
    REPLY=${REPLY:-1}
    BACKUP_FILE="${BACKUP_FILES[$((REPLY-1))]}"
fi

# 检查备份文件是否存在
if [ ! -f "$BACKUP_FILE" ]; then
    log_error "备份文件不存在：$BACKUP_FILE"
    exit 1
fi

log_success "使用备份文件：$BACKUP_FILE"
BACKUP_SIZE=$(ls -lh "$BACKUP_FILE" | awk '{print $5}')
log_info "备份大小：$BACKUP_SIZE"
echo ""

# ============ 步骤 3: 检查并安装 OpenClaw ============
log_info "步骤 3/8: 检查 OpenClaw 安装..."
echo ""

OPENCLAW_INSTALLED=false

if command -v openclaw &> /dev/null; then
    log_success "OpenClaw 已安装"
    OPENCLAW_VERSION=$(openclaw --version 2>&1 | head -1)
    log_info "版本：$OPENCLAW_VERSION"
    OPENCLAW_INSTALLED=true
else
    log_warning "OpenClaw 未安装"
fi

if [ "$OPENCLAW_INSTALLED" = false ]; then
    echo ""
    log_info "正在安装 OpenClaw..."
    
    # 尝试自动安装
    if curl -fsSL https://openclaw.ai/install.sh -o /tmp/openclaw-install.sh 2>/dev/null; then
        log_success "下载安装脚本成功"
        echo ""
        log_info "执行安装命令："
        echo "  bash /tmp/openclaw-install.sh"
        echo ""
        read -p "是否现在安装？(y/n): " -n 1 -r
        echo ""
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            bash /tmp/openclaw-install.sh
            log_success "OpenClaw 安装完成"
        else
            log_warning "跳过安装，请手动安装后继续"
            log_info "安装命令：curl -fsSL https://openclaw.ai/install.sh | bash"
            pause_for_user
        fi
    else
        log_warning "无法下载安装脚本"
        log_info "请手动安装 OpenClaw："
        echo "  curl -fsSL https://openclaw.ai/install.sh | bash"
        pause_for_user
    fi
fi

# 再次检查
if ! command -v openclaw &> /dev/null; then
    log_error "OpenClaw 仍未安装，无法继续"
    exit 1
fi

echo ""

# ============ 步骤 4: 停止 OpenClaw 服务 ============
log_info "步骤 4/8: 停止 OpenClaw 服务..."
echo ""

if openclaw gateway status 2>/dev/null | grep -q "running"; then
    log_info "OpenClaw 服务正在运行，正在停止..."
    openclaw gateway stop
    sleep 2
    log_success "OpenClaw 服务已停止"
else
    log_info "OpenClaw 服务未运行，跳过"
fi

echo ""

# ============ 步骤 5: 备份现有配置（如果有） ============
log_info "步骤 5/8: 备份现有配置..."
echo ""

if [ -d ~/.openclaw ]; then
    OLD_BACKUP="$HOME/.openclaw.old.$(date +%Y%m%d_%H%M%S)"
    log_warning "发现现有配置目录：~/.openclaw"
    log_info "将备份到：$OLD_BACKUP"
    
    read -p "是否备份现有配置？(y/n): " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        mv ~/.openclaw "$OLD_BACKUP"
        log_success "现有配置已备份到：$OLD_BACKUP"
    else
        log_warning "将直接覆盖现有配置"
        rm -rf ~/.openclaw
    fi
else
    log_info "未发现现有配置，跳过备份"
fi

echo ""

# ============ 步骤 6: 创建目录结构 ============
log_info "步骤 6/8: 创建目录结构..."
echo ""

log_info "创建 OpenClaw 目录..."
mkdir -p ~/.openclaw
mkdir -p ~/.openclaw/workspace
mkdir -p ~/.openclaw/agents
mkdir -p ~/.openclaw/cron
mkdir -p ~/.openclaw/identity
mkdir -p ~/.openclaw/channels
mkdir -p ~/.openclaw/extensions
mkdir -p ~/.openclaw/backup

log_success "目录结构已创建"
echo ""

# ============ 步骤 7: 解压备份文件 ============
log_info "步骤 7/8: 解压备份文件..."
echo ""

TEMP_DIR=$(mktemp -d)
log_info "临时目录：$TEMP_DIR"

log_info "解压备份文件..."
tar -xzf "$BACKUP_FILE" -C "$TEMP_DIR"

# 查找解压后的目录
BACKUP_CONTENT_DIR=$(find "$TEMP_DIR" -maxdepth 1 -type d -name "openclaw-backup-*" | head -1)

if [ -z "$BACKUP_CONTENT_DIR" ]; then
    log_error "备份文件结构异常"
    exit 1
fi

log_info "备份内容目录：$BACKUP_CONTENT_DIR"
echo ""

log_info "复制配置文件..."

# 复制各个目录
if [ -d "$BACKUP_CONTENT_DIR/openclaw.json" ]; then
    cp "$BACKUP_CONTENT_DIR/openclaw.json" ~/.openclaw/
    log_success "  ✅ openclaw.json"
fi

if [ -d "$BACKUP_CONTENT_DIR/workspace" ]; then
    cp -r "$BACKUP_CONTENT_DIR/workspace"/* ~/.openclaw/workspace/ 2>/dev/null || true
    log_success "  ✅ workspace/"
fi

if [ -d "$BACKUP_CONTENT_DIR/agents" ]; then
    cp -r "$BACKUP_CONTENT_DIR/agents"/* ~/.openclaw/agents/ 2>/dev/null || true
    log_success "  ✅ agents/"
fi

if [ -d "$BACKUP_CONTENT_DIR/cron" ]; then
    cp -r "$BACKUP_CONTENT_DIR/cron"/* ~/.openclaw/cron/ 2>/dev/null || true
    log_success "  ✅ cron/"
fi

if [ -d "$BACKUP_CONTENT_DIR/identity" ]; then
    cp -r "$BACKUP_CONTENT_DIR/identity"/* ~/.openclaw/identity/ 2>/dev/null || true
    log_success "  ✅ identity/"
fi

if [ -d "$BACKUP_CONTENT_DIR/channels" ]; then
    cp -r "$BACKUP_CONTENT_DIR/channels"/* ~/.openclaw/channels/ 2>/dev/null || true
    log_success "  ✅ channels/"
fi

if [ -d "$BACKUP_CONTENT_DIR/extensions" ]; then
    cp -r "$BACKUP_CONTENT_DIR/extensions"/* ~/.openclaw/extensions/ 2>/dev/null || true
    log_success "  ✅ extensions/"
fi

# 清理临时目录
rm -rf "$TEMP_DIR"

log_success "配置恢复完成"
echo ""

# ============ 步骤 8: 配置检查和提醒 ============
log_info "步骤 8/8: 配置检查和提醒..."
echo ""

log_warning "⚠️  重要：需要手动配置以下内容！"
echo ""

echo "┌─────────────────────────────────────────────────────────┐"
echo "│  📝 必须配置的项目：                                    │"
echo "├─────────────────────────────────────────────────────────┤"
echo "│                                                         │"
echo "│  1️⃣  阿里云 DashScope API Key                           │"
echo "│     位置：~/.openclaw/openclaw.json                     │"
echo "│     字段：models.providers.dashscope-coding.apiKey      │"
echo "│     获取：https://dashscope.console.aliyun.com/         │"
echo "│                                                         │"
echo "│  2️⃣  钉钉配置                                            │"
echo "│     位置：~/.openclaw/openclaw.json                     │"
echo "│     字段：channels.dingtalk.clientId                    │"
echo "│           channels.dingtalk.clientSecret                │"
echo "│     获取：钉钉开放平台                                   │"
echo "│                                                         │"
echo "│  3️⃣  QQ Bot 配置 (如果使用 QQ)                            │"
echo "│     位置：~/.openclaw/openclaw.json                     │"
echo "│     字段：channels.qqbot.appId                          │"
echo "│           channels.qqbot.clientSecret                   │"
echo "│     获取：QQ 开放平台                                     │"
echo "│                                                         │"
echo "└─────────────────────────────────────────────────────────┘"
echo ""

log_info "编辑配置文件："
echo "  nano ~/.openclaw/openclaw.json"
echo "  或"
echo "  vim ~/.openclaw/openclaw.json"
echo ""

pause_for_user

# ============ 步骤 9: 启动 OpenClaw ============
log_info "启动 OpenClaw 服务..."
echo ""

openclaw gateway start
sleep 3

if openclaw gateway status 2>/dev/null | grep -q "running"; then
    log_success "OpenClaw 服务已启动"
else
    log_warning "OpenClaw 服务启动失败，请检查日志"
    log_info "查看日志：openclaw gateway logs"
fi

echo ""

# ============ 步骤 10: 验证恢复 ============
log_info "验证恢复..."
echo ""

echo "┌─────────────────────────────────────────────────────────┐"
echo "│  ✅ 验证清单：                                          │"
echo "├─────────────────────────────────────────────────────────┤"
echo "│                                                         │"
echo "□  1. 运行 openclaw status 检查状态                       │"
echo "□  2. 运行 openclaw channels list 检查渠道                │"
echo "□  3. 运行 openclaw cron list 检查定时任务                │"
echo "□  4. 检查 skills: ls ~/.openclaw/workspace/skills/       │"
echo "□  5. 发送测试消息确认钉钉/QQ 连接正常                      │"
echo "│                                                         │"
echo "└─────────────────────────────────────────────────────────┘"
echo ""

log_success "恢复完成！"
echo ""

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📌 后续步骤："
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "1. 配置 API Keys（见上方提醒）"
echo "2. 运行：openclaw status"
echo "3. 运行：openclaw channels list"
echo "4. 运行：openclaw cron list"
echo "5. 测试消息发送"
echo ""
echo "遇到问题请查看："
echo "  - 日志：openclaw gateway logs"
echo "  - 文档：https://docs.openclaw.ai"
echo "  - 恢复指南：$(dirname "$BACKUP_FILE")/恢复指南.md"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# 显示恢复指南位置
RESTORE_GUIDE=$(find ~/.openclaw/workspace -name "恢复指南.md" 2>/dev/null | head -1)
if [ -n "$RESTORE_GUIDE" ]; then
    log_info "详细恢复指南：$RESTORE_GUIDE"
fi

echo ""
log_success "🦞 欢迎回来！"
