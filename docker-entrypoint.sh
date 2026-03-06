#!/bin/bash
set -e

echo "🦞 OpenClaw Sub-Node Starting..."
echo "================================"
echo ""

# =============================================================================
# SSH Tunnel to Parent Gateway (Redis Center)
# =============================================================================
if [ -f /home/openclaw/.ssh/openclaw-ssh.pem ]; then
    echo "🔐 Setting up SSH key..."
    
    # Copy SSH key to writable location (permissions can't be changed on mounted files)
    mkdir -p /tmp/openclaw-ssh
    cp /home/openclaw/.ssh/openclaw-ssh.pem /tmp/openclaw-ssh/openclaw-ssh.pem
    chmod 600 /tmp/openclaw-ssh/openclaw-ssh.pem
    
    echo "🔐 Starting SSH tunnel to parent gateway..."
    echo "   Target: root@${PARENT_HOST:-localhost}"
    echo "   Tunnel: ${REDIS_LOCAL_PORT} (local) → ${REDIS_REMOTE_PORT} (parent Redis)"
    echo ""
    
    # Start SSH tunnel in background using the copied key
    # 使用 autossh 启动隧道（替换你的命令）
    # -M 0：禁用 autossh 的额外监控端口（使用 SSH 内置的 ServerAlive）
    # -o ExitOnForwardFailure=yes：端口转发失败时立即退出，触发重连
    nohup autossh -M 0 \
        -N \
        -i /tmp/openclaw-ssh/openclaw-ssh.pem \
        -o StrictHostKeyChecking=no \
        -o UserKnownHostsFile=/dev/null \
        -o ServerAliveInterval=60 \
        -o ServerAliveCountMax=3 \
        -o ExitOnForwardFailure=yes \
        -L ${REDIS_LOCAL_PORT}:127.0.0.1:${REDIS_REMOTE_PORT} \
        -p ${SSH_PORT:-22} \
        root@${PARENT_HOST:-localhost} \
        > /tmp/ssh-tunnel.log 2>&1 &
    
    SSH_PID=$!
    echo "   SSH tunnel PID: $SSH_PID"
    
    # Wait for tunnel to establish
    echo ""
    echo "⏳ Waiting for SSH tunnel..."
    sleep 3
    
    # Verify tunnel with retries
    TUNNEL_READY=false
    for i in {1..5}; do
        if nc -z 127.0.0.1 ${REDIS_LOCAL_PORT} 2>/dev/null; then
            echo "✅ SSH tunnel established successfully"
            TUNNEL_READY=true
            break
        else
            echo "   Attempt $i/5: Waiting for tunnel..."
            sleep 2
        fi
    done
    
    if [ "$TUNNEL_READY" = false ]; then
        echo "⚠️ SSH tunnel may not be ready. Log:"
        cat /tmp/ssh-tunnel.log 2>/dev/null || true
    fi
    
    # Check if SSH process is still running
    if ! kill -0 $SSH_PID 2>/dev/null; then
        echo "⚠️ SSH tunnel process exited. Log:"
        cat /tmp/ssh-tunnel.log 2>/dev/null || true
    fi
else
    echo "⚠️ SSH key not found at /home/openclaw/.ssh/openclaw-ssh.pem"
    echo "   Please mount the SSH key when starting the container"
    echo "   Example: -v ./openclaw-ssh.pem:/home/openclaw/.ssh/openclaw-ssh.pem:ro"
fi

echo ""

# =============================================================================
# Configuration Check
# =============================================================================
echo "📋 Configuration check:"

if [ -f /home/openclaw/.openclaw/openclaw.json ]; then
    echo "   Config file: ✅ exists"
    echo ""
    echo "   Gateway config:"
    grep -A 10 '"gateway"' /home/openclaw/.openclaw/openclaw.json 2>/dev/null | head -12 || echo "   (unable to read)"
    echo ""
    
    # Check Redis config
    if grep -q '"redis"' /home/openclaw/.openclaw/openclaw.json 2>/dev/null; then
        echo "   Redis config: ✅ found"
        grep -A 8 '"redis"' /home/openclaw/.openclaw/openclaw.json 2>/dev/null | head -10
    else
        echo "   Redis config: ⚠️ not found (add to openclaw.json)"
    fi
else
    echo "   Config file: ❌ not found"
    echo "   Please mount openclaw.json when starting the container"
fi

echo ""

# =============================================================================
# Redis Connection Test
# =============================================================================
if [ "$TUNNEL_READY" = true ]; then
    echo "📡 Testing Redis connection..."
    REDIS_PASSWORD=${REDIS_PASSWORD:-your_password}
    
    if command -v redis-cli &> /dev/null; then
        if redis-cli -h 127.0.0.1 -p ${REDIS_LOCAL_PORT} -a "$REDIS_PASSWORD" PING 2>/dev/null | grep -q "PONG"; then
            echo "✅ Redis connection successful"
        else
            echo "⚠️ Redis connection failed (check password and tunnel)"
        fi
    else
        if nc -z 127.0.0.1 ${REDIS_LOCAL_PORT} 2>/dev/null; then
            echo "✅ Redis port is reachable"
        else
            echo "❌ Redis port is not reachable"
        fi
    fi
    echo ""
fi

# =============================================================================
# Start OpenClaw
# =============================================================================
echo "🚀 Starting OpenClaw gateway..."
echo "================================"
echo ""

# Execute the main command
exec "$@"
