<template>
  <div class="setting-page">
    <div class="page-inner">
      <div class="page-header">
        <h1 class="title">系统设置</h1>
        <p class="subtitle">管理窗口行为、私有服务器节点与版本信息</p>
      </div>

      <!-- 1. 桌面端常规设置 -->
      <section
        v-if="ipcRenderer"
        class="setting-card"
      >
        <div class="card-title">窗口与常规</div>
        <div class="setting-row">
          <div class="row-meta">
            <div class="row-label">主窗口始终置顶</div>
            <div class="row-desc">开启后主控窗口悬浮在其他软件上方，方便随时查看设备码</div>
          </div>
          <n-switch v-model:value="cacheStore.isAlwaysOnTop" />
        </div>
      </section>

      <!-- 2. 私有化服务器节点配置 -->
      <section class="setting-card">
        <div class="card-title-bar">
          <div class="card-title">服务器与网络节点</div>
          <button
            class="action-btn"
            @click="showUrlModalCpt = true"
          >
            修改节点
          </button>
        </div>

        <div class="endpoint-list">
          <div
            class="endpoint-row"
            @click="handleCopy(getAxiosBaseUrl() || AXIOS_BASEURL)"
          >
            <span class="ep-tag">API</span>
            <span class="ep-val">{{ getAxiosBaseUrl() || AXIOS_BASEURL }}</span>
            <span class="ep-copy">点击复制</span>
          </div>
          <div
            class="endpoint-row"
            @click="handleCopy(getWssUrl() || WEBSOCKET_URL)"
          >
            <span class="ep-tag">WSS</span>
            <span class="ep-val">{{ getWssUrl() || WEBSOCKET_URL }}</span>
            <span class="ep-copy">点击复制</span>
          </div>
          <div
            class="endpoint-row"
            @click="handleCopy(getCoturnUrl() || COTURN_URL)"
          >
            <span class="ep-tag">TURN</span>
            <span class="ep-val">{{ getCoturnUrl() || COTURN_URL }}</span>
            <span class="ep-copy">点击复制</span>
          </div>
        </div>
      </section>

      <!-- 3. 低延迟办公建议 -->
      <section class="setting-card">
        <div class="card-title">低延迟串流引擎说明</div>
        <div class="tips-grid">
          <div class="tip-box">
            <div class="tip-head">⚡ P2P 优先直连</div>
            <div class="tip-body">
              同局域网或穿透成功时自动走 WebRTC 端到端直连，不经中继服务器，延迟低至 5–20ms。
            </div>
          </div>
          <div class="tip-box">
            <div class="tip-head">🔒 DTLS + SRTP 端到端加密</div>
            <div class="tip-body">
              音视频画面与键鼠控制指令均通过 WebRTC 强制加密通道传输，保障办公数据安全。
            </div>
          </div>
        </div>
      </section>

      <!-- 4. 关于与版本 -->
      <section class="setting-card">
        <div class="card-title">关于 {{ PRODUCT_NAME }}</div>
        <div class="setting-row">
          <div class="row-meta">
            <div class="row-label">
              当前版本：v{{ appStore.version }}
            </div>
            <div class="row-desc">
              构建日期：{{ appStore.lastBuildDate || '最新云端构建' }}
            </div>
          </div>
          <div class="about-actions">
            <button
              class="ghost-btn"
              @click="
                handleOpenExternal({
                  windowId: WINDOW_ID_ENUM.remote,
                  url: WEB_DESK_URL,
                })
              "
            >
              打开网页端
            </button>
            <button
              v-if="ipcRenderer"
              class="action-btn"
              @click="handleDeskVersionCheck"
            >
              检查更新
            </button>
          </div>
        </div>
      </section>
    </div>

    <UrlModalCpt
      v-if="showUrlModalCpt"
      @close="showUrlModalCpt = false"
    ></UrlModalCpt>
  </div>
</template>

<script lang="ts" setup>
import { copyToClipBoard } from 'billd-utils';
import { ref, watch } from 'vue';

import { fetchDeskVersionCheck } from '@/api/deskVersion';
import {
  AXIOS_BASEURL,
  COTURN_URL,
  PRODUCT_NAME,
  WEB_DESK_URL,
  WEBSOCKET_URL,
  WINDOW_ID_ENUM,
} from '@/constant';
import { useIpcRendererSend } from '@/hooks/use-ipcRendererSend';
import { useAppStore } from '@/store/app';
import { usePiniaCacheStore } from '@/store/cache';
import { ipcRenderer } from '@/utils';
import {
  getAxiosBaseUrl,
  getCoturnUrl,
  getWssUrl,
} from '@/utils/localStorage/app';

import UrlModalCpt from './urlModal.vue';

const appStore = useAppStore();
const cacheStore = usePiniaCacheStore();
const showUrlModalCpt = ref(false);
const { handleOpenExternal, handlesetAlwaysOnTop } = useIpcRendererSend();

function handleCopy(str: string) {
  copyToClipBoard(str);
  window.$message.success('已复制到剪贴板');
}

watch(
  () => cacheStore.isAlwaysOnTop,
  () => {
    handlesetAlwaysOnTop({
      windowId: WINDOW_ID_ENUM.remote,
      flag: cacheStore.isAlwaysOnTop,
    });
  },
  { immediate: true }
);

async function handleDeskVersionCheck() {
  try {
    const res = await fetchDeskVersionCheck(appStore.version);
    if (res.code === 200 && res.data) {
      appStore.updateModalInfo = res.data;
      if (appStore.updateModalInfo?.checkUpdate === 2) {
        window.$message.success('当前已是最新版本');
      } else if (appStore.updateModalInfo?.isUpdate === 2) {
        window.$message.success('当前已是最新版本');
      }
    } else {
      window.$message.info('当前未配置更新服务或已是最新');
    }
  } catch {
    window.$message.info('暂未连接到更新服务器');
  }
}
</script>

<style lang="scss" scoped>
.setting-page {
  height: 100vh;
  padding: 58px 32px 28px;
  background: radial-gradient(
      circle at 80% 10%,
      rgba(59, 130, 246, 0.12),
      transparent 40%
    ),
    #0b0f19;
  overflow-y: auto;
  @extend %customScrollbar;

  .page-inner {
    max-width: 820px;
    margin: 0 auto;
    display: flex;
    flex-direction: column;
    gap: 16px;
  }

  .page-header {
    margin-bottom: 4px;
    .title {
      margin: 0;
      font-size: 22px;
      font-weight: 700;
      color: #f8fafc;
    }
    .subtitle {
      margin: 6px 0 0;
      font-size: 13px;
      color: #94a3b8;
    }
  }

  .setting-card {
    background: linear-gradient(
      145deg,
      rgba(22, 30, 48, 0.92),
      rgba(15, 21, 35, 0.96)
    );
    border: 1px solid rgba(148, 163, 184, 0.14);
    border-radius: 14px;
    padding: 20px 22px;

    .card-title-bar {
      display: flex;
      align-items: center;
      justify-content: space-between;
      margin-bottom: 14px;
      .card-title {
        margin-bottom: 0;
      }
    }

    .card-title {
      font-size: 14px;
      font-weight: 600;
      color: #e2e8f0;
      margin-bottom: 14px;
    }

    .setting-row {
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 16px;

      .row-label {
        font-size: 14px;
        font-weight: 500;
        color: #f1f5f9;
      }
      .row-desc {
        margin-top: 4px;
        font-size: 12px;
        color: #64748b;
      }
    }

    .endpoint-list {
      display: flex;
      flex-direction: column;
      gap: 8px;

      .endpoint-row {
        display: flex;
        align-items: center;
        gap: 12px;
        padding: 10px 14px;
        border-radius: 10px;
        background: rgba(11, 15, 25, 0.65);
        border: 1px solid rgba(148, 163, 184, 0.1);
        cursor: pointer;
        transition: border-color 0.15s ease;

        &:hover {
          border-color: rgba(59, 130, 246, 0.45);
          .ep-copy {
            opacity: 1;
          }
        }

        .ep-tag {
          width: 48px;
          text-align: center;
          font-size: 11px;
          font-weight: 700;
          padding: 2px 0;
          border-radius: 6px;
          background: rgba(59, 130, 246, 0.16);
          color: #60a5fa;
          flex-shrink: 0;
        }

        .ep-val {
          flex: 1;
          font-family: 'JetBrains Mono', Consolas, monospace;
          font-size: 13px;
          color: #cbd5e1;
          overflow: hidden;
          text-overflow: ellipsis;
          white-space: nowrap;
        }

        .ep-copy {
          font-size: 11px;
          color: #60a5fa;
          opacity: 0.55;
          transition: opacity 0.15s ease;
        }
      }
    }

    .tips-grid {
      display: grid;
      grid-template-columns: repeat(2, 1fr);
      gap: 12px;

      @media (max-width: 640px) {
        grid-template-columns: 1fr;
      }

      .tip-box {
        padding: 14px;
        border-radius: 10px;
        background: rgba(11, 15, 25, 0.55);
        border: 1px solid rgba(148, 163, 184, 0.1);

        .tip-head {
          font-size: 13px;
          font-weight: 600;
          color: #f1f5f9;
          margin-bottom: 6px;
        }
        .tip-body {
          font-size: 12px;
          line-height: 1.6;
          color: #94a3b8;
        }
      }
    }

    .about-actions {
      display: flex;
      align-items: center;
      gap: 10px;
    }

    .action-btn {
      height: 32px;
      padding: 0 14px;
      border-radius: 8px;
      border: none;
      background: linear-gradient(135deg, #3b82f6, #06b6d4);
      color: #fff;
      font-size: 12px;
      font-weight: 600;
      cursor: pointer;
    }

    .ghost-btn {
      height: 32px;
      padding: 0 14px;
      border-radius: 8px;
      border: 1px solid rgba(148, 163, 184, 0.24);
      background: transparent;
      color: #cbd5e1;
      font-size: 12px;
      cursor: pointer;
      &:hover {
        border-color: #3b82f6;
        color: #f8fafc;
      }
    }
  }
}
</style>
