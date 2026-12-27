<template>
  <n-config-provider
    :theme="darkTheme"
    :theme-overrides="themeOverrides"
  >
    <n-message-provider :max="3">
      <n-modal-provider>
        <n-dialog-provider>
          <router-view></router-view>
          <NaiveModal />
          <NaiveMessage />
        </n-dialog-provider>
      </n-modal-provider>
    </n-message-provider>
  </n-config-provider>
</template>

<script lang="ts" setup>
import { darkTheme, GlobalThemeOverrides, NConfigProvider } from 'naive-ui';
import { onMounted } from 'vue';

import '@/assets/css/commercial-ui.scss';

import {
  fetchDeskVersionByVersion,
  fetchDeskVersionCheck,
  fetchDeskVersionLatest,
} from '@/api/deskVersion';
import { APP_BUILD_INFO, WINDOW_ID_ENUM } from '@/constant';
import { useIpcRendererSend } from '@/hooks/use-ipcRendererSend';
import { useAppStore } from '@/store/app';
import { usePiniaCacheStore } from '@/store/cache';
import { ipcRenderer } from '@/utils';

const appStore = useAppStore();
const cacheStore = usePiniaCacheStore();

const { handlesetAlwaysOnTop } = useIpcRendererSend();

const themeOverrides: GlobalThemeOverrides = {
  common: {
    primaryColor: '#3b82f6',
    primaryColorHover: '#60a5fa',
    primaryColorPressed: '#2563eb',
    primaryColorSuppl: '#3b82f6',
    infoColor: '#38bdf8',
    successColor: '#22c55e',
    warningColor: '#f59e0b',
    errorColor: '#ef4444',
    bodyColor: '#0b0f19',
    cardColor: '#131926',
    modalColor: '#161e2e',
    popoverColor: '#1a2335',
    inputColor: '#0f1522',
    borderColor: 'rgba(148, 163, 184, 0.16)',
    textColorBase: '#f1f5f9',
    textColor1: '#f8fafc',
    textColor2: '#cbd5e1',
    textColor3: '#94a3b8',
    borderRadius: '10px',
    fontFamily:
      "'Inter', 'PingFang SC', 'Microsoft YaHei UI', 'Segoe UI', system-ui, -apple-system, sans-serif",
  },
  Radio: {
    dotColorActive: '#3b82f6',
    boxShadowActive: 'inset 0 0 0 1px #3b82f6',
    boxShadowHover: 'inset 0 0 0 1px #60a5fa',
    boxShadowFocus: 'inset 0 0 0 1px #3b82f6, 0 0 0 2px rgba(59, 130, 246, 0.25)',
    textColor: '#cbd5e1',
  },
  Button: {
    borderRadiusMedium: '10px',
    fontWeightStrong: '600',
  },
  Input: {
    color: '#0f1522',
    colorFocus: '#111827',
    border: '1px solid rgba(148, 163, 184, 0.18)',
    borderHover: '1px solid rgba(59, 130, 246, 0.55)',
    borderFocus: '1px solid #3b82f6',
    boxShadowFocus: '0 0 0 3px rgba(59, 130, 246, 0.2)',
  },
};

onMounted(() => {
  appStore.version = APP_BUILD_INFO?.pkgVersion || '0.2.0';
  appStore.lastBuildDate = APP_BUILD_INFO?.lastBuildDate || '';
  handlesetAlwaysOnTop({
    windowId: WINDOW_ID_ENUM.remote,
    flag: cacheStore.isAlwaysOnTop,
  });
  getClient();
  if (ipcRenderer) {
    handleDeskVersionCheck();
  }
});

async function handleDeskVersionCheck() {
  try {
    const res = await fetchDeskVersionCheck(appStore.version);
    if (res.code === 200 && res.data) {
      appStore.updateModalInfo = res.data;
    }
  } catch (error) {
    console.log(error);
  }
}

async function getClient() {
  try {
    let res;
    if (ipcRenderer) {
      res = await fetchDeskVersionByVersion(appStore.version);
    } else {
      res = await fetchDeskVersionLatest();
    }
    if (res.code === 200 && res.data) {
      appStore.deskVersionInfo = res.data;
    }
  } catch (error) {
    console.log(error);
  }
}
</script>

<style lang="scss" scoped></style>
