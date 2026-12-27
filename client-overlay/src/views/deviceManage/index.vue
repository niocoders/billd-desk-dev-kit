<template>
  <div class="device-page">
    <div class="page-header">
      <div>
        <h1 class="title">设备列表</h1>
        <p class="subtitle">
          共 {{ cacheStore.linkDeviceList.length }} 台历史受控设备，支持自定义备注与一键直连
        </p>
      </div>
      <div class="header-actions">
        <input
          v-model="keyword"
          type="text"
          class="search-input"
          placeholder="搜索设备代码或备注名..."
        />
      </div>
    </div>

    <div
      v-if="!filteredList.length"
      class="empty-state"
    >
      <div class="empty-icon">
        <svg
          viewBox="0 0 48 48"
          width="42"
          height="42"
          fill="none"
          stroke="currentColor"
          stroke-width="2"
        >
          <rect
            x="6"
            y="8"
            width="36"
            height="24"
            rx="4"
          />
          <path d="M16 40h16M24 32v8" />
        </svg>
      </div>
      <div class="empty-title">
        {{ keyword ? '未找到匹配的设备' : '暂无最近连接设备' }}
      </div>
      <div class="empty-desc">
        {{
          keyword
            ? '请尝试其他设备代码或备注关键词'
            : '发起一次远程连接后，设备会自动保存在这里，方便下次一键直连'
        }}
      </div>
      <button
        v-if="!keyword"
        class="primary-btn"
        @click="router.push({ name: routerName.remote })"
      >
        前往发起连接
      </button>
    </div>

    <div
      v-else
      class="device-grid"
    >
      <div
        v-for="item in filteredList"
        :key="item.remoteDeskUserUuid"
        class="device-card"
      >
        <div class="card-top">
          <div class="device-avatar">
            <svg
              viewBox="0 0 24 24"
              width="20"
              height="20"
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
          </div>
          <div class="device-info">
            <div
              v-if="editingUuid === item.remoteDeskUserUuid"
              class="remark-edit"
            >
              <input
                v-model="editingRemark"
                class="remark-input"
                placeholder="输入设备备注（如：公司主机）"
                maxlength="24"
                @keyup.enter="saveRemark(item.remoteDeskUserUuid)"
                @blur="saveRemark(item.remoteDeskUserUuid)"
              />
            </div>
            <div
              v-else
              class="device-name"
              @click="startEditRemark(item.remoteDeskUserUuid)"
            >
              <span>{{ remarks[item.remoteDeskUserUuid] || '未命名设备' }}</span>
              <span class="edit-hint">编辑备注</span>
            </div>
            <div class="device-uuid">
              {{ formatUuid(item.remoteDeskUserUuid) }}
            </div>
          </div>
        </div>

        <div class="card-actions">
          <button
            class="connect-btn"
            @click="handleQuickConnect(item.remoteDeskUserUuid)"
          >
            一键连接
          </button>
          <button
            class="ghost-btn"
            title="复制设备代码"
            @click="handleCopyUuid(item.remoteDeskUserUuid)"
          >
            复制
          </button>
          <button
            class="ghost-btn danger"
            title="移除记录"
            @click="handleDelLinkDeviceList(item)"
          >
            移除
          </button>
        </div>
      </div>
    </div>
  </div>
</template>

<script lang="ts" setup>
import { copyToClipBoard } from 'billd-utils';
import { computed, onMounted, ref } from 'vue';
import { useRouter } from 'vue-router';

import { routerName } from '@/router';
import { usePiniaCacheStore } from '@/store/cache';

const REMARK_STORAGE_KEY = 'my_remote_desk_device_remarks';

const router = useRouter();
const cacheStore = usePiniaCacheStore();

const keyword = ref('');
const remarks = ref<Record<string, string>>({});
const editingUuid = ref('');
const editingRemark = ref('');

onMounted(() => {
  try {
    const raw = localStorage.getItem(REMARK_STORAGE_KEY);
    if (raw) {
      remarks.value = JSON.parse(raw);
    }
  } catch {
    remarks.value = {};
  }
});

const filteredList = computed(() => {
  const kw = keyword.value.trim().toLowerCase();
  if (!kw) return cacheStore.linkDeviceList;
  return cacheStore.linkDeviceList.filter((item) => {
    const uuid = String(item.remoteDeskUserUuid || '').toLowerCase();
    const remark = String(remarks.value[item.remoteDeskUserUuid] || '').toLowerCase();
    return uuid.includes(kw) || remark.includes(kw);
  });
});

function formatUuid(uuid: string) {
  const s = String(uuid || '');
  return s.length === 8 ? `${s.slice(0, 4)} ${s.slice(4)}` : s;
}

function startEditRemark(uuid: string) {
  editingUuid.value = uuid;
  editingRemark.value = remarks.value[uuid] || '';
}

function saveRemark(uuid: string) {
  const val = editingRemark.value.trim();
  if (val) {
    remarks.value[uuid] = val;
  } else {
    delete remarks.value[uuid];
  }
  try {
    localStorage.setItem(REMARK_STORAGE_KEY, JSON.stringify(remarks.value));
  } catch {
    // ignore storage quota errors
  }
  editingUuid.value = '';
}

function handleQuickConnect(uuid: string) {
  cacheStore.remoteDeskUserUuid = uuid;
  router.push({ name: routerName.remote });
  window.$message.info(`已填入设备 ${uuid}，点击「连接」即可发起远控`);
}

function handleCopyUuid(uuid: string) {
  copyToClipBoard(uuid);
  window.$message.success('设备代码已复制');
}

function handleDelLinkDeviceList(item: any) {
  cacheStore.linkDeviceList = cacheStore.linkDeviceList.filter(
    (v) => v.remoteDeskUserUuid !== item.remoteDeskUserUuid
  );
  window.$message.success('已从列表移除');
}
</script>

<style lang="scss" scoped>
.device-page {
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

  .page-header {
    max-width: 820px;
    margin: 0 auto 22px;
    display: flex;
    align-items: flex-end;
    justify-content: space-between;
    gap: 16px;
    flex-wrap: wrap;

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

    .search-input {
      width: 240px;
      height: 38px;
      padding: 0 14px;
      border-radius: 10px;
      border: 1px solid rgba(148, 163, 184, 0.2);
      background: #131926;
      color: #f1f5f9;
      font-size: 13px;
      outline: none;
      transition: border-color 0.18s ease, box-shadow 0.18s ease;

      &::placeholder {
        color: #64748b;
      }
      &:focus {
        border-color: #3b82f6;
        box-shadow: 0 0 0 3px rgba(59, 130, 246, 0.2);
      }
    }
  }

  .empty-state {
    max-width: 820px;
    margin: 48px auto 0;
    padding: 48px 24px;
    border-radius: 16px;
    background: rgba(19, 25, 38, 0.72);
    border: 1px dashed rgba(148, 163, 184, 0.2);
    text-align: center;

    .empty-icon {
      color: #3b82f6;
      opacity: 0.75;
      margin-bottom: 14px;
    }
    .empty-title {
      font-size: 16px;
      font-weight: 600;
      color: #e2e8f0;
    }
    .empty-desc {
      margin-top: 8px;
      font-size: 13px;
      color: #64748b;
    }
    .primary-btn {
      margin-top: 20px;
      height: 38px;
      padding: 0 22px;
      border-radius: 10px;
      border: none;
      background: linear-gradient(135deg, #3b82f6, #06b6d4);
      color: #fff;
      font-size: 13px;
      font-weight: 600;
      cursor: pointer;
    }
  }

  .device-grid {
    max-width: 820px;
    margin: 0 auto;
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(340px, 1fr));
    gap: 14px;

    .device-card {
      background: linear-gradient(
        145deg,
        rgba(22, 30, 48, 0.92),
        rgba(15, 21, 35, 0.96)
      );
      border: 1px solid rgba(148, 163, 184, 0.14);
      border-radius: 14px;
      padding: 18px;
      display: flex;
      flex-direction: column;
      gap: 16px;
      transition: border-color 0.18s ease, transform 0.18s ease;

      &:hover {
        border-color: rgba(59, 130, 246, 0.45);
        transform: translateY(-1px);
      }

      .card-top {
        display: flex;
        align-items: center;
        gap: 14px;

        .device-avatar {
          width: 44px;
          height: 44px;
          border-radius: 12px;
          background: rgba(59, 130, 246, 0.14);
          border: 1px solid rgba(59, 130, 246, 0.28);
          color: #60a5fa;
          display: flex;
          align-items: center;
          justify-content: center;
          flex-shrink: 0;
        }

        .device-info {
          flex: 1;
          min-width: 0;

          .device-name {
            display: flex;
            align-items: center;
            gap: 8px;
            font-size: 15px;
            font-weight: 600;
            color: #f8fafc;
            cursor: pointer;

            .edit-hint {
              font-size: 11px;
              font-weight: 400;
              color: #60a5fa;
              opacity: 0;
              transition: opacity 0.15s ease;
            }
            &:hover .edit-hint {
              opacity: 1;
            }
          }

          .remark-input {
            width: 100%;
            height: 28px;
            padding: 0 8px;
            border-radius: 6px;
            border: 1px solid #3b82f6;
            background: #0b0f19;
            color: #f8fafc;
            font-size: 13px;
            outline: none;
          }

          .device-uuid {
            margin-top: 4px;
            font-family: 'JetBrains Mono', Consolas, monospace;
            font-size: 14px;
            font-weight: 600;
            color: #94a3b8;
            letter-spacing: 1px;
          }
        }
      }

      .card-actions {
        display: flex;
        align-items: center;
        gap: 8px;

        .connect-btn {
          flex: 1;
          height: 34px;
          border-radius: 9px;
          border: none;
          background: linear-gradient(135deg, #3b82f6, #06b6d4);
          color: #fff;
          font-size: 13px;
          font-weight: 600;
          cursor: pointer;
          transition: opacity 0.15s ease;
          &:hover {
            opacity: 0.92;
          }
        }

        .ghost-btn {
          height: 34px;
          padding: 0 12px;
          border-radius: 9px;
          border: 1px solid rgba(148, 163, 184, 0.2);
          background: rgba(15, 23, 42, 0.6);
          color: #cbd5e1;
          font-size: 12px;
          cursor: pointer;
          transition: all 0.15s ease;

          &:hover {
            border-color: rgba(59, 130, 246, 0.5);
            color: #f8fafc;
          }
          &.danger:hover {
            border-color: rgba(239, 68, 68, 0.6);
            color: #fca5a5;
            background: rgba(239, 68, 68, 0.12);
          }
        }
      }
    }
  }
}
</style>
