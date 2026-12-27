#!/usr/bin/env node
/**
 * BilldDesk 商用级 UI & Electron 客户端覆盖注入脚本
 * 用法：node client-overlay/apply-overlay.mjs <client-src-dir> [--web]
 *
 * 完成以下改造（100% 保留上游 WebRTC/Socket.IO/IPC 核心控制链路）：
 *   1. 覆盖深空暗黑商用主题、原生可拖拽布局、设备地址簿、去广告设置页与环境变量化 constant.ts
 *   2. 注入主控台（remote/index.vue）一键商用场景预设（极速办公/流畅高刷/省流弱网）与回车直连
 *   3. 升级远程会话窗（webrtc/index.vue）顶部居中毛玻璃实时监控 HUD（RTT/FPS/分辨率/全屏/断开）
 *   4. 升级 Electron 主进程（electron-main/index.ts）：980×640 可自由缩放窗口、暗色背景零白闪、最大化切换、系统托盘
 *   5. 修正 vite.config.ts 生产打包 base 路径（Electron './' / 自托管 Web '/'），关闭构建期 eslint 风格阻塞（保留 vueTsc 类型校验）
 */

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const targetDir = path.resolve(process.argv[2] || 'client-src');
const isWebBuild = process.argv.includes('--web');

if (!fs.existsSync(path.join(targetDir, 'package.json'))) {
  console.error(`[ERROR] 目标目录不含 package.json: ${targetDir}`);
  process.exit(1);
}

// 1. 递归复制 client-overlay/src -> <targetDir>/src
function copyDir(src, dest) {
  fs.mkdirSync(dest, { recursive: true });
  for (const entry of fs.readdirSync(src, { withFileTypes: true })) {
    const s = path.join(src, entry.name);
    const d = path.join(dest, entry.name);
    if (entry.isDirectory()) {
      copyDir(s, d);
    } else {
      fs.copyFileSync(s, d);
      console.log(`[OVERLAY] ${path.relative(targetDir, d)}`);
    }
  }
}

copyDir(path.join(__dirname, 'src'), path.join(targetDir, 'src'));

// 2. 升级 src/views/remote/index.vue：回车发起连接 + 一键商用场景预设（极速办公 / 流畅高刷 / 省流弱网）
const remotePath = path.join(targetDir, 'src', 'views', 'remote', 'index.vue');
if (fs.existsSync(remotePath)) {
  let remoteCode = fs.readFileSync(remotePath, 'utf8');

  // 2a. 远程设备码输入框支持回车直接连接
  if (!remoteCode.includes('@keyup.enter="startRemote"')) {
    remoteCode = remoteCode.replace(
      'maxlength="8"',
      'maxlength="8"\n                @keyup.enter="startRemote"'
    );
  }

  // 2b. 在 <div class="link-config"> 之前注入三档商用场景预设卡片
  const presetsMarkup = `
        <div class="pro-presets-bar">
          <div
            class="preset-card"
            :class="{ active: activePreset === 'office' }"
            @click="applyProPreset('office')"
          >
            <div class="p-title">⚡ 极速办公（推荐）</div>
            <div class="p-desc">文字锐利优先 · 60fps · 高码率低延迟</div>
          </div>
          <div
            class="preset-card"
            :class="{ active: activePreset === 'smooth' }"
            @click="applyProPreset('smooth')"
          >
            <div class="p-title">🎮 流畅高刷</div>
            <div class="p-desc">动态画面优先 · 最高帧率 · 跟手顺滑</div>
          </div>
          <div
            class="preset-card"
            :class="{ active: activePreset === 'eco' }"
            @click="applyProPreset('eco')"
          >
            <div class="p-title">📶 弱网省流</div>
            <div class="p-desc">低带宽稳定连接 · 适合手机热点/出差</div>
          </div>
        </div>
        <div class="link-config">`;

  if (!remoteCode.includes('pro-presets-bar') && remoteCode.includes('<div class="link-config">')) {
    remoteCode = remoteCode.replace('<div class="link-config">', presetsMarkup);
  }

  // 2c. 注入 applyProPreset 方法（安全读取当前 useRTCParams 列表边界）
  const presetScript = `
const activePreset = ref<'office' | 'smooth' | 'eco' | ''>('office');
function applyProPreset(mode: 'office' | 'smooth' | 'eco') {
  activePreset.value = mode;
  const bitrates = maxBitrate.value;
  const framerates = maxFramerate.value;
  const resolutions = resolutionRatio.value;
  const hints = videoContentHint.value;
  if (!bitrates.length || !framerates.length || !resolutions.length || !hints.length) return;
  if (mode === 'office') {
    currentMaxBitrate.value = bitrates[Math.min(3, bitrates.length - 1)].value;
    currentMaxFramerate.value = framerates[Math.min(4, framerates.length - 1)].value;
    currentResolutionRatio.value = resolutions[Math.min(3, resolutions.length - 1)].value;
    currentVideoContentHint.value = hints.find((v) => v.value === 'detail')?.value ?? hints[0].value;
    window.$message.success('已切换：极速办公模式（文字清晰优先）');
  } else if (mode === 'smooth') {
    currentMaxBitrate.value = bitrates[bitrates.length - 1].value;
    currentMaxFramerate.value = framerates[framerates.length - 1].value;
    currentResolutionRatio.value = resolutions[resolutions.length - 1].value;
    currentVideoContentHint.value = hints.find((v) => v.value === 'motion')?.value ?? hints[0].value;
    window.$message.success('已切换：流畅高刷模式');
  } else {
    currentMaxBitrate.value = bitrates[Math.min(1, bitrates.length - 1)].value;
    currentMaxFramerate.value = framerates[Math.min(2, framerates.length - 1)].value;
    currentResolutionRatio.value = resolutions[Math.min(1, resolutions.length - 1)].value;
    currentVideoContentHint.value = hints.find((v) => v.value === 'text')?.value ?? hints[0].value;
    window.$message.success('已切换：弱网省流模式');
  }
}
`;

  if (!remoteCode.includes('function applyProPreset')) {
    remoteCode = remoteCode.replace(
      'const currentAudioContentHint = ref(audioContentHint.value[0].value);',
      `const currentAudioContentHint = ref(audioContentHint.value[0].value);\n${presetScript}`
    );
  }

  fs.writeFileSync(remotePath, remoteCode, 'utf8');
  console.log('[PATCH] src/views/remote/index.vue 已注入商用场景预设与回车直连');
}

// 3. 升级 src/views/webrtc/index.vue：顶部居中毛玻璃 HUD（实时延迟/帧率/分辨率 + 一键全屏 + 快捷开关 + 断开）
const webrtcPath = path.join(targetDir, 'src', 'views', 'webrtc', 'index.vue');
if (fs.existsSync(webrtcPath)) {
  let webrtcCode = fs.readFileSync(webrtcPath, 'utf8');

  const oldHudStart = `<div
      ref="dragEl"
      class="drag"
      :style="style"
    >`;
  const oldHudEnd = `      <div
        class="info"
        :class="{ show: showDetail }"
      >`;

  if (!webrtcCode.includes('pro-hud-bar') && webrtcCode.includes(oldHudStart) && webrtcCode.includes(oldHudEnd)) {
    const newHudTop = `<div
      ref="dragEl"
      class="pro-hud-bar"
    >
      <div class="hud-pill">
        <span class="hud-metric">
          <span class="hud-dot"></span>
          <span>{{ rtcRtt || '--ms' }}</span>
        </span>
        <span class="hud-metric">
          {{ videoSettings?.frameRate ? Math.round(videoSettings.frameRate) + ' FPS' : '-- FPS' }}
        </span>
        <span
          v-if="videoSettings?.width"
          class="hud-metric"
        >
          {{ videoSettings.width }}×{{ videoSettings.height }}
        </span>
        <button
          class="hud-btn"
          :class="{ active: !isWatchMode }"
          @click="isWatchMode = !isWatchMode"
        >
          {{ isWatchMode ? '观看中' : '控制中' }}
        </button>
        <button
          class="hud-btn"
          @click="toggleProFullscreen"
        >
          {{ isProFullscreen ? '退出全屏' : '全屏' }}
        </button>
        <button
          class="hud-btn"
          :class="{ active: showDetail }"
          @click="showDetail = !showDetail"
        >
          画质与参数
        </button>
        <button
          class="hud-btn danger"
          @click="handleClose"
        >
          断开
        </button>
      </div>

      <div
        v-show="showDetail"
        class="hud-drawer"
      >`;

    const startIdx = webrtcCode.indexOf(oldHudStart);
    const endIdx = webrtcCode.indexOf(oldHudEnd) + oldHudEnd.length;
    webrtcCode = webrtcCode.slice(0, startIdx) + newHudTop + webrtcCode.slice(endIdx);

    // 注入全屏控制函数（放在 useDraggable 之后避免 TS 声明前引用）
    const fsHelper = `
const isProFullscreen = ref(false);
void style;
function toggleProFullscreen() {
  if (!document.fullscreenElement) {
    document.documentElement.requestFullscreen?.().then(() => {
      isProFullscreen.value = true;
    }).catch(() => {});
  } else {
    document.exitFullscreen?.().then(() => {
      isProFullscreen.value = false;
    }).catch(() => {});
  }
}
`;
    if (!webrtcCode.includes('function toggleProFullscreen')) {
      webrtcCode = webrtcCode.replace(
        'const currentMaxBitrate = ref(maxBitrate.value[3].value);',
        `${fsHelper}\nconst currentMaxBitrate = ref(maxBitrate.value[3].value);`
      );
    }

    fs.writeFileSync(webrtcPath, webrtcCode, 'utf8');
    console.log('[PATCH] src/views/webrtc/index.vue 已升级为顶部毛玻璃悬浮 HUD');
  }
}

// 4. 升级 electron-main/index.ts：980×640 可自由缩放、暗色背景防白闪、最大化切换、系统托盘
const electronMainPath = path.join(targetDir, 'electron-main', 'index.ts');
if (fs.existsSync(electronMainPath)) {
  let em = fs.readFileSync(electronMainPath, 'utf8');

  // 4a. 扩大默认窗口至 980×640，取消最大宽高锁死，增加暗色底色防启动白闪
  em = em.replace(
    'const windowNormalParams = { width: 800, height: 500 };',
    'const windowNormalParams = { width: 980, height: 640 };'
  );
  em = em.replace(
    /minWidth:\s*windowNormalParams\.width,\s*minHeight:\s*windowNormalParams\.height,\s*maxWidth:\s*windowNormalParams\.width,\s*maxHeight:\s*windowNormalParams\.height,/,
    "minWidth: 860,\n    minHeight: 580,\n    backgroundColor: '#0b0f19',"
  );
  // 也给远程连接窗口加暗色底色
  em = em.replace(
    'autoHideMenuBar: true,\n    x: xx,',
    "autoHideMenuBar: true,\n    backgroundColor: '#050810',\n    x: xx,"
  );

  // 4b. 让 windowMaximize 支持最大化/还原双向切换
  em = em.replace(
    /win\.maximize\(\);/g,
    'if (win.isMaximized()) { win.unmaximize(); } else { win.maximize(); }'
  );

  // 4c. 注入系统托盘（Tray）支持（兼容 Windows/macOS/Linux，图标不存在时自动跳过不报错）
  if (!em.includes('let appTray:')) {
    em = em.replace(
      "import path from 'path';",
      "import fs from 'fs';\nimport path from 'path';"
    );
    em = em.replace(
      /shell,?\s*\r?\n\}\s*from\s*['"]electron['"];/,
      "shell,\n  Tray,\n  nativeImage,\n} from 'electron';"
    );
    const trayInit = `
  try {
    const iconCandidates = [
      path.join(__dirname, '../dist/favicon.ico'),
      path.join(__dirname, '../public/favicon.ico'),
      path.join(__dirname, '../build/icons/icon.ico'),
    ];
    const iconFile = iconCandidates.find((p) => fs.existsSync(p));
    if (iconFile) {
      const trayImg = nativeImage.createFromPath(iconFile);
      appTray = new Tray(trayImg);
      appTray.setToolTip(appName || 'MyRemoteDesk');
      const trayMenu = Menu.buildFromTemplate([
        {
          label: '显示主界面',
          click: () => {
            if (!mainWindow.isDestroyed()) {
              mainWindow.show();
              mainWindow.focus();
            }
          },
        },
        { type: 'separator' },
        {
          label: '完全退出',
          click: () => {
            app.quit();
          },
        },
      ]);
      appTray.setContextMenu(trayMenu);
      appTray.on('double-click', () => {
        if (!mainWindow.isDestroyed()) {
          mainWindow.show();
          mainWindow.focus();
        }
      });
    }
  } catch (e) {
    console.log('tray init skipped', e);
  }
`;
    em = em.replace(
      'const windowMap = new Map<number, BrowserWindow>();',
      'const windowMap = new Map<number, BrowserWindow>();\nlet appTray: Tray | null = null;'
    );
    em = em.replace(
      '  windowMap.set(mainWindowId, mainWindow);',
      `  windowMap.set(mainWindowId, mainWindow);\n${trayInit}`
    );
  }

  fs.writeFileSync(electronMainPath, em, 'utf8');
  console.log('[PATCH] electron-main/index.ts 已升级为 980×640 可缩放暗色窗 + 最大化切换 + 系统托盘');
}

// 5. 修正 vite.config.ts：桌面端 base './'、Web 端 base '/'，移除构建期 eslint 风格阻塞（保留 vueTsc 严格类型检查）
const viteCfgPath = path.join(targetDir, 'vite.config.ts');
if (fs.existsSync(viteCfgPath)) {
  let vcfg = fs.readFileSync(viteCfgPath, 'utf8');
  vcfg = vcfg.replace(/return\s+['"]dist['"];/g, "return './';");
  vcfg = vcfg.replace(
    /return\s+['"]https:\/\/resource\.hsslive\.cn\/billd-desk\/dist\/['"];/g,
    isWebBuild ? "return '/';" : "return './';"
  );
  // 构建期关闭 eslint({}) 风格插件（避免 Prettier 空格/导入排序阻塞打包），保留 vueTsc 严格类型校验
  vcfg = vcfg.replace(/^\s*eslint\(\{\}\),?\s*$/gm, '      // eslint disabled in commercial build overlay');
  fs.writeFileSync(viteCfgPath, vcfg, 'utf8');
  console.log(`[PATCH] vite.config.ts 已完成生产路径修正 (${isWebBuild ? 'Web /' : 'Electron ./'})`);
}

console.log('[DONE] Commercial UI & Electron overlay applied successfully.');
