<!-- BannerManage.vue - 首页轮播图管理页面 -->
<template>
  <div class="banner-manage">
    <!-- ========== 操作栏 ========== -->
    <div class="card-container">
      <el-button type="primary" :icon="Plus" @click="handleAdd">新增轮播图</el-button>
    </div>

    <!-- ========== 轮播图表格 ========== -->
    <div class="card-container">
      <el-table
        v-loading="loading"
        :data="bannerList"
        stripe
        border
        style="width: 100%"
        empty-text="暂无轮播图数据"
      >
        <el-table-column label="预览图" width="140" align="center">
          <template #default="{ row }">
            <el-image
              v-if="row.image_url"
              :src="normalizeImageUrl(row.image_url)"
              style="width: 110px; height: 40px; border-radius: 4px"
              fit="cover"
            >
              <template #error>
                <div class="img-fallback">图片加载失败</div>
              </template>
            </el-image>
            <span v-else class="img-fallback">无图片</span>
          </template>
        </el-table-column>
        <el-table-column prop="title" label="标题" min-width="150" show-overflow-tooltip />
        <el-table-column prop="link_url" label="跳转链接" min-width="160" show-overflow-tooltip>
          <template #default="{ row }">{{ row.link_url || '--' }}</template>
        </el-table-column>
        <el-table-column prop="sort_order" label="排序值" width="90" align="center" />

        <!-- 状态开关：启用/停用 -->
        <el-table-column label="状态" width="110" align="center">
          <template #default="{ row }">
            <el-switch
              v-model="row.status"
              :active-value="1"
              :inactive-value="0"
              active-text="启用"
              inactive-text="停用"
              inline-prompt
              size="small"
              :loading="togglingIds.has(row.id)"
              :disabled="togglingIds.has(row.id)"
              @change="handleToggleStatus(row)"
            />
          </template>
        </el-table-column>

        <el-table-column label="操作" width="150" align="center" fixed="right">
          <template #default="{ row }">
            <el-button type="primary" size="small" :icon="Edit" link @click="handleEdit(row)">编辑</el-button>
            <el-button type="danger" size="small" :icon="Delete" link @click="handleDelete(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
    </div>

    <!-- ========== 新增/编辑 Dialog ========== -->
    <el-dialog
      v-model="dialogVisible"
      :title="editing.id ? '编辑轮播图' : '新增轮播图'"
      width="520px"
      :close-on-click-modal="false"
      destroy-on-close
    >
      <el-form ref="formRef" :model="editing" :rules="formRules" label-width="90px">
        <el-form-item label="标题" prop="title">
          <el-input v-model="editing.title" placeholder="例如：新品上市 唐风齐胸襦裙" />
        </el-form-item>
        <el-form-item label="图片地址" prop="imageUrl">
          <div class="image-upload-row">
            <el-input v-model="editing.imageUrl" placeholder="图片URL（建议 1200×400，jpg/png/gif/webp，≤10MB）" />
            <el-upload
              :show-file-list="false"
              accept=".jpg,.jpeg,.png,.gif,.webp"
              :http-request="handleUpload"
              class="upload-btn"
            >
              <el-button :loading="uploading" plain>上传图片</el-button>
            </el-upload>
          </div>
        </el-form-item>
        <el-form-item label="预览">
          <el-image
            v-if="editing.imageUrl"
            :src="normalizeImageUrl(editing.imageUrl)"
            style="width: 100%; height: 140px; border-radius: 6px"
            fit="cover"
          >
            <template #error><div class="img-fallback">图片加载失败</div></template>
          </el-image>
        </el-form-item>
        <el-form-item label="跳转链接" prop="linkUrl">
          <el-input v-model="editing.linkUrl" placeholder="例如：/product/1 或 /products?categoryId=2" />
        </el-form-item>
        <el-form-item label="排序值" prop="sortOrder">
          <el-input-number v-model="editing.sortOrder" :min="0" :step="1" style="width: 100%" />
        </el-form-item>
        <el-form-item label="状态">
          <el-switch
            v-model="editing.status"
            :active-value="1"
            :inactive-value="0"
            active-text="启用"
            inactive-text="停用"
            inline-prompt
          />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="submitLoading" @click="handleSubmit">确定</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Plus, Edit, Delete } from '@element-plus/icons-vue'
import { adminApi } from '@/api'
import { normalizeImageUrl } from '@/utils/image'

const bannerList = ref([])
const loading = ref(false)
const dialogVisible = ref(false)
const submitLoading = ref(false)
const uploading = ref(false)
const formRef = ref(null)

// 正在切换状态的轮播图 id，防止连点造成两次请求
const togglingIds = ref(new Set())

const editing = reactive({
  id: null,
  title: '',
  imageUrl: '',
  linkUrl: '',
  sortOrder: 0,
  status: 1,
})

const formRules = {
  imageUrl: [{ required: true, message: '请输入或上传图片', trigger: 'blur' }],
}

async function fetchBanners() {
  loading.value = true
  try {
    const res = await adminApi.getBanners()
    if (res.code === 200) {
      // 后端返回扁平数组（无分页）
      const data = res.data
      bannerList.value = Array.isArray(data) ? data : (data?.records || data?.list || [])
    }
  } catch {
    // 错误由拦截器处理
  } finally {
    loading.value = false
  }
}

function handleAdd() {
  editing.id = null
  editing.title = ''
  editing.imageUrl = ''
  editing.linkUrl = ''
  editing.sortOrder = 0
  editing.status = 1
  dialogVisible.value = true
}

function handleEdit(row) {
  editing.id = row.id
  editing.title = row.title || ''
  editing.imageUrl = row.image_url || ''
  editing.linkUrl = row.link_url || ''
  editing.sortOrder = row.sort_order || 0
  editing.status = row.status === 0 ? 0 : 1
  dialogVisible.value = true
}

// 上传图片：成功后把地址填进表单
async function handleUpload(options) {
  uploading.value = true
  try {
    const res = await adminApi.uploadFile(options.file)
    if (res && res.code === 200 && res.data && res.data.url) {
      editing.imageUrl = res.data.url
      ElMessage.success('上传成功')
    }
  } catch {
    // 错误由拦截器处理
  } finally {
    uploading.value = false
  }
}

async function handleSubmit() {
  const valid = await formRef.value?.validate().catch(() => false)
  if (!valid) return
  submitLoading.value = true
  try {
    const data = {
      title: editing.title,
      imageUrl: normalizeImageUrl(editing.imageUrl),
      linkUrl: editing.linkUrl,
      sortOrder: editing.sortOrder,
      status: editing.status,
    }
    const res = editing.id
      ? await adminApi.updateBanner(editing.id, data)
      : await adminApi.createBanner(data)
    if (res && res.code === 200) {
      ElMessage.success(editing.id ? '更新成功' : '创建成功')
      dialogVisible.value = false
      fetchBanners()
    }
  } catch {
    // 错误由拦截器处理
  } finally {
    submitLoading.value = false
  }
}

async function handleToggleStatus(row) {
  if (togglingIds.value.has(row.id)) return
  togglingIds.value.add(row.id)
  try {
    const res = await adminApi.updateBanner(row.id, {
      title: row.title,
      imageUrl: normalizeImageUrl(row.image_url),
      linkUrl: row.link_url,
      sortOrder: row.sort_order,
      status: row.status,
    })
    if (res && res.code === 200) {
      ElMessage.success(row.status === 1 ? '已启用' : '已停用')
    } else {
      row.status = row.status === 1 ? 0 : 1
    }
  } catch {
    row.status = row.status === 1 ? 0 : 1
  } finally {
    togglingIds.value.delete(row.id)
  }
}

function handleDelete(row) {
  ElMessageBox.confirm(`确定要删除轮播图「${row.title || row.image_url}」吗？`, '删除确认', {
    confirmButtonText: '确定',
    cancelButtonText: '取消',
    type: 'warning',
  }).then(async () => {
    try {
      const res = await adminApi.deleteBanner(row.id)
      if (res && res.code === 200) {
        ElMessage.success('删除成功')
        fetchBanners()
      }
    } catch {
      // 错误由拦截器处理
    }
  }).catch(() => {})
}

onMounted(() => fetchBanners())
</script>

<style scoped>
.image-upload-row {
  display: flex;
  gap: 8px;
  width: 100%;
}

.image-upload-row .el-input {
  flex: 1;
}

.upload-btn {
  flex-shrink: 0;
}

.img-fallback {
  width: 110px;
  height: 40px;
  display: flex;
  align-items: center;
  justify-content: center;
  background: var(--color-bg-card);
  color: var(--color-text-placeholder);
  font-size: 12px;
  border-radius: 4px;
}
</style>
