#!/bin/bash
# Git 自动推送脚本 - 持续重试直到成功

REPO_DIR="/home/lwm/.openclaw-src"
LOG_FILE="/tmp/git_push.log"

echo "$(date): 开始尝试推送..." >> $LOG_FILE

cd $REPO_DIR

while true; do
    echo "$(date): 尝试推送..." >> $LOG_FILE
    
    # 先添加所有更改
    git add -A 2>/dev/null
    
    # 检查是否有要提交的
    if git diff --cached --quiet 2>/dev/null; then
        echo "$(date): 没有更改需要提交" >> $LOG_FILE
    else
        # 有更改，尝试推送
        if git commit -m "Update docker config $(date +%Y-%m-%d\ %H:%M)" 2>/dev/null; then
            echo "$(date): 提交成功，尝试推送..." >> $LOG_FILE
        fi
    fi
    
    # 尝试推送
    if timeout 60 git push 2>&1 | tee -a $LOG_FILE; then
        echo "$(date): ✅ 推送成功！" >> $LOG_FILE
        exit 0
    else
        echo "$(date): ❌ 推送失败，60秒后重试..." >> $LOG_FILE
        sleep 60
    fi
done
