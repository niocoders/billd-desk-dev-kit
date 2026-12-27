<template>
  <div class="layout">
    <!-- 顶部原生可拖拽标题栏 -->
    <div
      v-if="useCustomBar"
      class="system-bar"
    >
      <div class="bar-left">
        <div
          v-if="appStore.isMac"
          class="mac-controls"
        >
          <button
            class="mac-dot close"
            title="关闭"
            @click="handleClose"
          ></button>
          <button
            class="mac-dot min"
            title="最小化"
            @click="handleMin"
          ></button>
          <button
            class="mac-dot max"
            title="最大化"
            @click="handleMax"
          ></button>
        </div>
        <div
          v-else
          class="win-brand"
        >
          <span class="brand-dot"></span>
          <span class="brand-title">{{ PRODUCT_NAME }}</span>
          <span class="brand-badge">PRO</span>
        </div>
      </div>

      <div
        v-if="!appStore.isMac"
        class="win-controls"
      >
        <button
          class="win-btn"
          title="最小化"
          @click="handleMin"
        >
          <svg
            viewBox="0 0 12 12"
            width="11"
            height="11"
          >
            <rect
              x="1"
              y="5.5"
              width="10"
              height="1.2"
              rx="0.6"
              fill="currentColor"
            />
          </svg>
        </button>
        <button
          class="win-btn"
          title="最大化 / 还原"
          @click="handleMax"
        >
          <svg
            viewBox="0 0 12 12"
            width="11"
            height="11"
          >
            <rect
              x="1.5"
              y="1.5"
              width="9"
              height="9"
              rx="1.5"
              fill="none"
              stroke="currentColor"
              stroke-width="1.2"
            />
          </svg>
        </button>
        <button
          class="win-btn close"
          title="关闭"
          @click="handleClose"
        >
          <svg
            viewBox="0 0 12 12"
            width="11"
            height="11"
          >
            <path
              d="M2.2 2.2 L9.8 9.8 M9.8 2.2 L2.2 9.8"
              stroke="currentColor"
              stroke-width="1.35"
              stroke-linecap="round"
            />
          </svg>
        </button>
      </div>
    </div>

    <!-- 左侧专业深色侧边栏 -->
    <aside class="sidebar">
      <div class="brand-card">
        <div class="logo-box">
          <svg
            viewBox="0 0 32 32"
            width="24"
            height="24"
            fill="none"
          >
            <rect
              x="3"
              y="5"
              width="26"
              height="18"
              rx="4"
              stroke="url(#brandGrad)"
              stroke-width="2.4"
            />
            <path
              d="M11 27h10M16 23v4"
              stroke="url(#brandGrad)"
              stroke-width="2.4"
              stroke-linecap="round"
            />
            <path
              d="M12.5 14l2.5 2.5 5-5"
              stroke="#38bdf8"
              stroke-width="2.2"
              stroke-linecap="round"
              stroke-linejoin="round"
            />
            <defs>
              <linearGradient
                id="brandGrad"
                x1="3"
                y1="5"
                x2="29"
                y2="27"
                gradientUnits="userSpaceOnUse"
              >
                <stop stop-color="#3b82f6" />
                <stop
                  offset="1"
                  stop-color="#06b6d4"
                />
              </linearGradient>
            </defs>
          </svg>
        </div>
        <div class="brand-meta">
          <div class="name">{{ PRODUCT_NAME }}</div>
          <div class="status">
            <span class="pulse-dot"></span>
            <span>P2P 引擎就绪</span>
          </div>
        </div>
      </div>

      <nav class="nav-list">
        <div
          class="nav-item"
          :class="{ active: route.name === routerName.remote }"
          @click="router.push({ name: routerName.remote })"
        >
          <svg
            class="nav-icon"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="2"
          >
            <rect
              x="2"
              y="3"
              width="20"
              height="14"
              rx="2.5"
            />
            <path d="M8 21h8M12 17v4" />
          </svg>
          <span>远程控制</span>
        </div>

        <div
          class="nav-item"
          :class="{ active: route.name === routerName.deviceManage }"
          @click="router.push({ name: routerName.deviceManage })"
        >
          <svg
            class="nav-icon"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="2"
          >
            <rect
              x="3"
              y="4"
              width="18"
              height="6"
              rx="1.5"
            />
            <rect
              x="3"
              y="14"
              width="18"
              height="6"
              rx="1.5"
            />
            <circle
              cx="7"
              cy="7"
              r="1"
              fill="currentColor"
            />
            <circle
              cx="7"
              cy="17"
              r="1"
              fill="currentColor"
            />
          </svg>
          <span>设备列表</span>
        </div>

        <div
          class="nav-item"
          :class="{ active: route.name === routerName.setting }"
          @click="router.push({ name: routerName.setting })"
        >
          <svg
            class="nav-icon"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            stroke-width="2"
          >
            <circle
              cx="12"
              cy="12"
              r="3"
            />
            <path
              d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-4 0v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1 0-4h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9c.26.6.85 1 1.51 1H21a2 2 0 0 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"
            />
          </svg>
          <span>系统设置</span>
        </div>
      </nav>

      <div class="sidebar-footer">
        <div
          class="version-pill"
          @click="handleOpenDebug"
        >
          <span>v{{ appStore.version }}</span>
          <span class="enc-tag">AES / DTLS</span>
        </div>
        <div
          v-if="appStore.showDebug"
          class="debug-actions"
        >
          <span @click="windowReload">刷新</span>
          <span @click="handleOpenDevTools({ windowId: WINDOW_ID_ENUM.remote })">
            控制台
          </span>
        </div>
      </div>
    </aside>

    <!-- 主内容区 -->
    <main class="view">
      <RouterView></RouterView>
    </main>

    <UpdateModal
      v-if="
        appStore.updateModalInfo &&
        appStore.updateModalInfo?.checkUpdate === 1 &&
        appStore.updateModalInfo?.isUpdate === 1
      "
      @close="appStore.updateModalInfo.isUpdate = 2"
    ></UpdateModal>
    <DisableModal
      v-if="
        appStore.updateModalInfo &&
        appStore.updateModalInfo?.disableList.find(
          (v) => v.version === appStore.version
        )
      "
    ></DisableModal>
  </div>
</template>

<script lang="ts" setup>
import { getRandomString, windowReload } from 'billd-utils';
import { onMounted, ref } from 'vue';
import { useRoute, useRouter } from 'vue-router';

import { PRODUCT_NAME, WINDOW_ID_ENUM } from '@/constant';
import { IPC_EVENT } from '@/event';
import { useIpcRendererSend } from '@/hooks/use-ipcRendererSend';
import { IIpcRendererData } from '@/interface';
import { routerName } from '@/router';
import { useAppStore } from '@/store/app';
import {
  ipcRenderer,
  ipcRendererInvoke,
  ipcRendererOn,
  ipcRendererSend,
} from '@/utils';

const appStore = useAppStore();
const router = useRouter();
const route = useRoute();

const { handleOpenDevTools } = useIpcRendererSend();
const useCustomBar = ref(true);
const clickNum = ref(1);

onMounted(() => {
  if (!ipcRenderer) {
    useCustomBar.value = false;
  }
  init();
});

async function init() {
  if (!ipcRenderer) return;
  const res = await ipcRendererInvoke({
    windowId: WINDOW_ID_ENUM.remote,
    channel: IPC_EVENT.getPlatform,
    requestId: getRandomString(8),
    data: {},
  });
  if (res?.code === 0 && res?.data?.platform === 'darwin') {
    appStore.isMac = true;
  }
}

ipcRendererOn(
  IPC_EVENT.response_open_about,
  (_event, data: IIpcRendererData) => {
    console.log('response_open_about', data);
    ipcRendererSend({
      windowId: 0,
      channel: IPC_EVENT.createWindow,
      requestId: getRandomString(8),
      data: {
        windowId: WINDOW_ID_ENUM.about,
        width: 550,
        height: 380,
        route: routerName.about,
        query: {},
        useWorkAreaSize: false,
        frame: true,
      },
    });
  }
);

ipcRendererOn(
  IPC_EVENT.response_open_version,
  (_event, data: IIpcRendererData) => {
    console.log('response_open_version', data);
    ipcRendererSend({
      windowId: 0,
      channel: IPC_EVENT.createWindow,
      requestId: getRandomString(8),
      data: {
        windowId: WINDOW_ID_ENUM.version,
        width: 300,
        height: 300,
        route: routerName.version,
        query: {},
        useWorkAreaSize: false,
        frame: true,
      },
    });
  }
);

function handleOpenDebug() {
  if (clickNum.value < 5) {
    clickNum.value += 1;
    setTimeout(() => {
      clickNum.value = 1;
    }, 3000);
  } else {
    appStore.showDebug = !appStore.showDebug;
    clickNum.value = 1;
  }
}

function handleClose() {
  ipcRendererSend({
    windowId: WINDOW_ID_ENUM.remote,
    channel: IPC_EVENT.closeAllWindow,
    requestId: getRandomString(8),
    data: {},
  });
}

function handleMin() {
  ipcRendererSend({
    windowId: WINDOW_ID_ENUM.remote,
    channel: IPC_EVENT.windowMinimize,
    requestId: getRandomString(8),
    data: {},
  });
}

function handleMax() {
  ipcRendererSend({
    windowId: WINDOW_ID_ENUM.remote,
    channel: IPC_EVENT.windowMaximize,
    requestId: getRandomString(8),
    data: {},
  });
}
</script>

<style lang="scss" scoped>
$sidebar-width: 210px;

.layout {
  display: flex;
  width: 100vw;
  height: 100vh;
  background: #0b0f19;
  color: #f1f5f9;
  overflow: hidden;

  .system-bar {
    position: fixed;
    top: 0;
    left: 0;
    right: 0;
    z-index: 999;
    height: $top-system-bar-height;
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 0 0 0 16px;
    -webkit-app-region: drag;
    user-select: none;

    .bar-left {
      display: flex;
      align-items: center;
      gap: 10px;
    }

    .win-brand {
      display: flex;
      align-items: center;
      gap: 8px;
      font-size: 12px;
      font-weight: 600;
      color: #cbd5e1;

      .brand-dot {
        width: 8px;
        height: 8px;
        border-radius: 50%;
        background: linear-gradient(135deg, #3b82f6, #06b6d4);
      }

      .brand-badge {
        font-size: 10px;
        padding: 1px 6px;
        border-radius: 999px;
        background: rgba(59, 130, 246, 0.2);
        color: #60a5fa;
        border: 1px solid rgba(59, 130, 246, 0.35);
      }
    }

    .mac-controls {
      display: flex;
      align-items: center;
      gap: 8px;
      -webkit-app-region: no-drag;

      .mac-dot {
        width: 12px;
        height: 12px;
        border-radius: 50%;
        border: none;
        cursor: pointer;
        &.close {
          background: #ff5f57;
        }
        &.min {
          background: #febc2e;
        }
        &.max {
          background: #28c840;
        }
      }
    }

    .win-controls {
      display: flex;
      align-items: stretch;
      height: 100%;
      -webkit-app-region: no-drag;

      .win-btn {
        width: 46px;
        height: 100%;
        border: none;
        background: transparent;
        color: #94a3b8;
        display: flex;
        align-items: center;
        justify-content: center;
        cursor: pointer;
        transition: background 0.15s ease, color 0.15s ease;

        &:hover {
          background: rgba(148, 163, 184, 0.14);
          color: #f8fafc;
        }
        &.close:hover {
          background: #ef4444;
          color: #ffffff;
        }
      }
    }
  }

  .sidebar {
    width: $sidebar-width;
    min-width: $sidebar-width;
    height: 100vh;
    background: #101624;
    border-right: 1px solid rgba(148, 163, 184, 0.12);
    display: flex;
    flex-direction: column;
    padding: 56px 14px 18px;

    .brand-card {
      display: flex;
      align-items: center;
      gap: 12px;
      padding: 12px;
      border-radius: 14px;
      background: rgba(255, 255, 255, 0.03);
      border: 1px solid rgba(148, 163, 184, 0.1);
      margin-bottom: 22px;

      .logo-box {
        width: 40px;
        height: 40px;
        border-radius: 12px;
        background: rgba(59, 130, 246, 0.14);
        border: 1px solid rgba(59, 130, 246, 0.3);
        display: flex;
        align-items: center;
        justify-content: center;
        flex-shrink: 0;
      }

      .brand-meta {
        overflow: hidden;
        .name {
          font-size: 14px;
          font-weight: 700;
          color: #f8fafc;
          white-space: nowrap;
          overflow: hidden;
          text-overflow: ellipsis;
        }
        .status {
          display: flex;
          align-items: center;
          gap: 6px;
          font-size: 11px;
          color: #94a3b8;
          margin-top: 3px;

          .pulse-dot {
            width: 7px;
            height: 7px;
            border-radius: 50%;
            background: #22c55e;
            box-shadow: 0 0 8px rgba(34, 197, 94, 0.8);
          }
        }
      }
    }

    .nav-list {
      display: flex;
      flex-direction: column;
      gap: 6px;
      flex: 1;

      .nav-item {
        display: flex;
        align-items: center;
        gap: 11px;
        height: 42px;
        padding: 0 14px;
        border-radius: 10px;
        color: #94a3b8;
        font-size: 14px;
        font-weight: 500;
        cursor: pointer;
        transition: all 0.18s ease;

        .nav-icon {
          width: 18px;
          height: 18px;
          flex-shrink: 0;
        }

        &:hover {
          background: rgba(148, 163, 184, 0.08);
          color: #f1f5f9;
        }

        &.active {
          background: linear-gradient(
            90deg,
            rgba(59, 130, 246, 0.24),
            rgba(6, 182, 212, 0.12)
          );
          color: #60a5fa;
          border: 1px solid rgba(59, 130, 246, 0.3);
          font-weight: 600;
        }
      }
    }

    .sidebar-footer {
      padding-top: 12px;
      border-top: 1px solid rgba(148, 163, 184, 0.1);

      .version-pill {
        display: flex;
        align-items: center;
        justify-content: space-between;
        padding: 8px 10px;
        border-radius: 10px;
        background: rgba(15, 23, 42, 0.7);
        font-size: 11px;
        color: #64748b;
        cursor: pointer;

        .enc-tag {
          font-size: 10px;
          padding: 1px 6px;
          border-radius: 6px;
          background: rgba(34, 197, 94, 0.12);
          color: #4ade80;
        }
      }

      .debug-actions {
        margin-top: 8px;
        display: flex;
        gap: 10px;
        font-size: 12px;
        color: #f87171;
        padding-left: 4px;
        span {
          cursor: pointer;
          &:hover {
            text-decoration: underline;
          }
        }
      }
    }
  }

  .view {
    flex: 1;
    min-width: 0;
    height: 100vh;
    overflow: hidden;
  }
}
</style>
