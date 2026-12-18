<!-- UserManage.vue - 用户管理页面 -->
<template>
  <div class="user-manage">
    <!-- ========== 搜索栏 ========== -->
    <div class="card-container">
      <div class="search-bar">
        <el-input
          v-model="searchKeyword"
          placeholder="搜索用户名/昵称/手机号"
          clearable
          style="width: 190px"
          @keyup.enter="handleSearch"
        />
        <el-select v-model="searchStatus" placeholder="账号状态" clearable style="width: 130px">
          <el-option label="全部" value="" />
          <el-option label="正常" :value="1" />
          <el-option label="禁用" :value="0" />
        </el-select>
        <el-date-picker
          v-model="dateRange"
          type="daterange"
          range-separator="至"
          start-placeholder="注册开始日期"
          end-placeholder="注册结束日期"
          value-format="YYYY-MM-DD"
          style="width: 260px"
        />
        <el-button type="primary" :icon="Search" @click="handleSearch">搜索</el-button>
        <el-button :icon="Refresh" @click="handleReset">重置</el-button>
      </div>
    </div>

    <!-- ========== 用户表格 ========== -->
    <div class="card-container">
      <el-table
        v-loading="loading"
        :data="userList"
        stripe
        border
        style="width: 100%"
        empty-text="暂无用户数据"
      >
        <el-table-column label="头像" width="70" align="center">
          <template #default="{ row }">
            <el-avatar :size="30" :src="row.avatar || undefined">{{ (row.nickname || row.username || '用').charAt(0) }}</el-avatar>
          </template>
        </el-table-column>

        <el-table-column prop="id" label="ID" width="60" align="center" />
        <el-table-column prop="username" label="用户名" min-width="110" show-overflow-tooltip />
        <el-table-column prop="nickname" label="昵称" min-width="110" show-overflow-tooltip>
          <template #default="{ row }">{{ row.nickname || '--' }}</template>
        </el-table-column>
        <el-table-column prop="phone" label="手机号" width="130" show-overflow-tooltip>
          <template #default="{ row }">{{ row.phone || '未填写' }}</template>
        </el-table-column>
        <el-table-column prop="email" label="邮箱" min-width="150" show-overflow-tooltip>
          <template #default="{ row }">{{ row.email || '--' }}</template>
        </el-table-column>
        <el-table-column label="角色" width="90" align="center">
          <template #default><el-tag size="small" type="info">普通用户</el-tag></template>
        </el-table-column>

        <!-- 状态 Switch -->
        <el-table-column label="状态" width="90" align="center">
          <template #default="{ row }">
            <el-switch
              v-model="row.status"
              :active-value="1"
              :inactive-value="0"
              active-text="启用"
              inactive-text="禁用"
              inline-prompt
              size="small"
              :loading="togglingIds.has(row.id)"
              :disabled="togglingIds.has(row.id)"
              @change="handleToggleStatus(row)"
            />
          </template>
        </el-table-column>

        <!-- 注册时间 -->
        <el-table-column prop="create_time" label="注册时间" min-width="160" show-overflow-tooltip />

        <el-table-column label="操作" width="200" align="center" fixed="right">
          <template #default="{ row }">
            <el-button type="primary" size="small" link @click="openDetail(row)">查看</el-button>
            <el-button type="warning" size="small" link @click="handleResetPassword(row)">重置密码</el-button>
            <el-button type="danger" size="small" link @click="handleDelete(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>

      <!-- 分页 -->
      <div class="pagination-wrap">
        <el-pagination
          v-model:current-page="pagination.page"
          v-model:page-size="pagination.pageSize"
          :total="pagination.total"
          :page-sizes="[10, 20, 50, 100]"
          layout="total, sizes, prev, pager, next, jumper"
          @size-change="fetchUsers"
          @current-change="fetchUsers"
        />
      </div>
    </div>

    <!-- ========== 用户详情抽屉 ========== -->
    <el-drawer v-model="detailVisible" title="用户详情" size="460px" destroy-on-close>
      <div v-if="detailLoading" v-loading="true" style="min-height: 160px"></div>
      <template v-else-if="detailUser">
        <div class="detail-head">
          <el-avatar :size="56" :src="detailUser.avatar || undefined">{{ (detailUser.nickname || detailUser.username || '用').charAt(0) }}</el-avatar>
          <div>
            <div class="detail-name">{{ detailUser.nickname || detailUser.username }}</div>
            <div class="detail-sub">{{ detailUser.username }} · ID {{ detailUser.id }}</div>
          </div>
          <el-tag :type="detailUser.status === 0 ? 'danger' : 'success'" style="margin-left:auto">
            {{ detailUser.status === 0 ? '已禁用' : '正常' }}
          </el-tag>
        </div>

        <el-descriptions :column="1" border size="small">
          <el-descriptions-item label="用户名">{{ detailUser.username }}</el-descriptions-item>
          <el-descriptions-item label="昵称">{{ detailUser.nickname || '--' }}</el-descriptions-item>
          <el-descriptions-item label="手机号">{{ detailUser.phone || '--' }}</el-descriptions-item>
          <el-descriptions-item label="邮箱">{{ detailUser.email || '--' }}</el-descriptions-item>
          <el-descriptions-item label="性别">{{ genderText(detailUser.gender) }}</el-descriptions-item>
          <el-descriptions-item label="注册时间">{{ detailUser.create_time || '--' }}</el-descriptions-item>
          <el-descriptions-item label="最近登录">{{ detailUser.last_login_time || '--' }}</el-descriptions-item>
        </el-descriptions>

        <h4 class="detail-section-title">交易与互动统计</h4>
        <div class="stat-grid">
          <div class="stat-box"><div class="stat-num">{{ detailUser.orderCount ?? 0 }}</div><div class="stat-name">订单数量</div></div>
          <div class="stat-box"><div class="stat-num">¥{{ Number(detailUser.totalSpent || 0).toFixed(2) }}</div><div class="stat-name">累计消费</div></div>
          <div class="stat-box"><div class="stat-num">{{ detailUser.favoriteCount ?? 0 }}</div><div class="stat-name">收藏数量</div></div>
          <div class="stat-box"><div class="stat-num">{{ detailUser.addressCount ?? 0 }}</div><div class="stat-name">收货地址</div></div>
        </div>

        <h4 class="detail-section-title">收货地址</h4>
        <div v-if="detailUser.addresses && detailUser.addresses.length" class="addr-list">
          <div v-for="a in detailUser.addresses" :key="a.id" class="addr-item">
            <b>{{ a.receiver_name }}</b> {{ a.receiver_phone }}
            <span class="addr-default" v-if="a.is_default">默认</span>
            <div class="addr-text">{{ a.province }}{{ a.city }}{{ a.district }}{{ a.detail }}</div>
          </div>
        </div>
        <div v-else class="addr-empty">该用户暂无收货地址</div>
      </template>
    </el-drawer>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Search, Refresh } from '@element-plus/icons-vue'
import { adminApi } from '@/api'

// ============ 搜索条件 ============
const searchKeyword = ref('')
const searchStatus = ref('')
const dateRange = ref([])

// ============ 用户列表 ============
const userList = ref([])
const loading = ref(false)

// 正在切换状态的用户 id 集合。
// 必须防连点：后端原先按"取反"语义，连点两次会翻转两次回到原状态，
// 界面上却弹了两次成功提示，看起来就像这个开关没生效。
const togglingIds = ref(new Set())

// ============ 分页 ============
const pagination = reactive({
  page: 1,
  pageSize: 10,
  total: 0
})

// ============ 详情抽屉 ============
const detailVisible = ref(false)
const detailLoading = ref(false)
const detailUser = ref(null)

function genderText(g) {
  if (g === 1) return '男'
  if (g === 2) return '女'
  return '保密'
}

// ============ 方法 ============

/**
 * 获取用户列表（分页 + 搜索）
 */
async function fetchUsers() {
  loading.value = true
  try {
    const params = {
      page: pagination.page,
      size: pagination.pageSize,
      keyword: searchKeyword.value
    }
    if (searchStatus.value !== '' && searchStatus.value !== undefined) params.status = searchStatus.value
    if (Array.isArray(dateRange.value) && dateRange.value.length === 2) {
      params.startDate = dateRange.value[0]
      params.endDate = dateRange.value[1]
    }
    const res = await adminApi.getUsers(params)
    if (res.code === 200) {
      userList.value = res.data.records || []
      pagination.total = res.data.total || 0
    }
  } catch {
    // 错误由拦截器处理
  } finally {
    loading.value = false
  }
}

/**
 * 搜索
 */
function handleSearch() {
  pagination.page = 1
  fetchUsers()
}

/**
 * 重置搜索
 */
function handleReset() {
  searchKeyword.value = ''
  searchStatus.value = ''
  dateRange.value = []
  pagination.page = 1
  fetchUsers()
}

/**
 * 切换用户启用/禁用状态
 */
async function handleToggleStatus(row) {
  if (togglingIds.value.has(row.id)) return
  togglingIds.value.add(row.id)
  try {
    // 显式把目标状态发给后端（后端按目标值写入，不再取反）
    const res = await adminApi.toggleUserStatus(row.id, row.status)
    if (res && res.code === 200) {
      ElMessage.success(row.status === 1 ? '已启用该用户' : '已禁用该用户')
    } else {
      // 失败则回退状态
      row.status = row.status === 1 ? 0 : 1
    }
  } catch {
    // 失败信息已由响应拦截器提示，这里只回退开关
    row.status = row.status === 1 ? 0 : 1
  } finally {
    togglingIds.value.delete(row.id)
  }
}

/**
 * 查看用户详情
 */
async function openDetail(row) {
  detailVisible.value = true
  detailLoading.value = true
  detailUser.value = null
  try {
    const res = await adminApi.getUserDetail(row.id)
    if (res && res.code === 200) detailUser.value = res.data
  } catch {
    // 错误由拦截器处理
  } finally {
    detailLoading.value = false
  }
}

/**
 * 重置密码
 */
function handleResetPassword(row) {
  ElMessageBox.confirm(
    `确定将用户「${row.nickname || row.username}」的密码重置为初始密码 123456 吗？`,
    '重置密码',
    { confirmButtonText: '确定重置', cancelButtonText: '取消', type: 'warning' }
  ).then(async () => {
    try {
      const res = await adminApi.resetUserPassword(row.id)
      if (res && res.code === 200) {
        ElMessage.success('密码已重置为 123456')
      }
    } catch {
      // 错误由拦截器处理
    }
  }).catch(() => {})
}

/**
 * 删除用户（软删除）
 */
function handleDelete(row) {
  ElMessageBox.confirm(
    `确定要删除用户「${row.nickname || row.username}」吗？删除后该用户将无法登录。`,
    '删除确认',
    { confirmButtonText: '确定删除', cancelButtonText: '取消', type: 'warning' }
  ).then(async () => {
    try {
      const res = await adminApi.deleteUser(row.id)
      if (res && res.code === 200) {
        ElMessage.success('删除成功')
        fetchUsers()
      }
    } catch {
      // 错误由拦截器处理
    }
  }).catch(() => {})
}

// ============ 页面加载 ============
onMounted(() => {
  fetchUsers()
})
</script>

<style scoped>
.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 16px;
}

.detail-head {
  display: flex;
  align-items: center;
  gap: 14px;
  margin-bottom: 18px;
}

.detail-name { font-size: 16px; font-weight: 600; color: var(--color-text-primary); }
.detail-sub { font-size: 12px; color: var(--color-text-secondary); margin-top: 2px; }

.detail-section-title {
  margin: 20px 0 10px;
  font-size: 15px;
  font-weight: 600;
  color: var(--color-text-primary);
  padding-left: 8px;
  border-left: 3px solid var(--color-primary);
}

.stat-grid {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  gap: 10px;
}

.stat-box {
  background: var(--color-bg-card);
  border-radius: var(--radius-base);
  padding: 12px;
  text-align: center;
}

.stat-num { font-size: 18px; font-weight: 700; color: var(--color-primary); }
.stat-name { font-size: 12px; color: var(--color-text-secondary); margin-top: 4px; }

.addr-list { display: flex; flex-direction: column; gap: 8px; }
.addr-item {
  background: var(--color-bg-card);
  border-radius: var(--radius-base);
  padding: 10px 12px;
  font-size: 13px;
  color: var(--color-text-regular);
}
.addr-default {
  font-size: 11px;
  color: var(--color-primary);
  border: 1px solid var(--color-accent);
  border-radius: 8px;
  padding: 0 6px;
  margin-left: 6px;
}
.addr-text { margin-top: 4px; color: var(--color-text-secondary); }
.addr-empty { font-size: 13px; color: var(--color-text-secondary); }
</style>
