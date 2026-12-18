<!-- ProductManage.vue - 商品管理页面 -->
<template>
  <div class="product-manage">
    <!-- ========== 操作栏 ========== -->
    <div class="card-container">
      <div class="search-bar">
        <el-input
          v-model="searchKeyword"
          placeholder="搜索商品名称"
          clearable
          @keyup.enter="handleSearch"
        />
        <el-select v-model="searchCategory" placeholder="商品分类" clearable>
          <el-option label="全部" value="" />
          <!-- 分类改为从 /admin/categories 动态读取，避免与分类管理页脱节 -->
          <el-option
            v-for="c in categoryOptions"
            :key="c.id"
            :label="c.name"
            :value="String(c.id)"
          />
        </el-select>
        <el-select v-model="searchStatus" placeholder="上架状态" clearable style="width: 130px">
          <el-option label="全部" value="" />
          <el-option label="上架" :value="1" />
          <el-option label="下架" :value="0" />
        </el-select>
        <el-input-number v-model="searchMinPrice" :min="0" :controls="false" placeholder="最低价" style="width: 110px" />
        <el-input-number v-model="searchMaxPrice" :min="0" :controls="false" placeholder="最高价" style="width: 110px" />
        <el-button type="primary" :icon="Search" @click="handleSearch">搜索</el-button>
        <el-button :icon="Refresh" @click="handleReset">重置</el-button>
        <el-button type="success" :icon="Plus" @click="handleEdit(null)">新增商品</el-button>
        <el-button
          type="danger"
          :icon="Delete"
          :disabled="!selectedRows.length"
          @click="handleBatchDelete"
        >批量删除</el-button>
      </div>
    </div>

    <!-- ========== 商品表格 ========== -->
    <div class="card-container">
      <el-table
        v-loading="loading"
        :data="productList"
        stripe
        border
        style="width: 100%"
        empty-text="暂无商品数据"
        @selection-change="handleSelectionChange"
      >
        <!-- 多选（用于批量删除） -->
        <el-table-column type="selection" width="48" align="center" />

        <!-- ID -->
        <el-table-column prop="id" label="ID" width="60" align="center" />

        <!-- 封面缩略图 -->
        <el-table-column label="封面" width="80" align="center">
          <template #default="{ row }">
            <el-image
              v-if="row.cover_image"
              :src="normalizeImageUrl(row.cover_image)"
              style="width: 50px; height: 50px; border-radius: 4px"
              fit="cover"
              :preview-src-list="[row.cover_image]"
              preview-teleported
            />
            <span v-else class="no-image">无图</span>
          </template>
        </el-table-column>

        <!-- 商品名称 -->
        <el-table-column prop="name" label="商品名称" min-width="160" show-overflow-tooltip />

        <!-- 分类 -->
        <el-table-column prop="category" label="分类" width="80" align="center">
          <template #default="{ row }">
            <el-tag size="small" type="info">{{ row.category_name || '未分类' }}</el-tag>
          </template>
        </el-table-column>

        <!-- 价格 -->
        <el-table-column label="价格 (¥)" width="130" align="center">
          <template #default="{ row }">
            <div class="price-cell">
              <span class="price-current">&yen;{{ formatPrice(row.promotion_price || row.price) }}</span>
            </div>
          </template>
        </el-table-column>

        <!-- 库存 -->
        <el-table-column prop="stock" label="库存" width="80" align="center" />

        <!-- 销量 -->
        <el-table-column prop="sales_count" label="销量" width="80" align="center" />

        <!-- 状态 Switch -->
        <el-table-column label="状态" width="90" align="center">
          <template #default="{ row }">
            <el-switch
              v-model="row.status"
              :active-value="1"
              :inactive-value="0"
              active-text="上架"
              inactive-text="下架"
              inline-prompt
              size="small"
              :loading="togglingIds.has(row.id)"
              :disabled="togglingIds.has(row.id)"
              @change="handleToggleStatus(row)"
            />
          </template>
        </el-table-column>

        <!-- 操作按钮 -->
        <el-table-column label="操作" width="160" align="center" fixed="right">
          <template #default="{ row }">
            <el-button type="primary" size="small" :icon="Edit" link @click="handleEdit(row)">
              编辑
            </el-button>
            <el-button type="danger" size="small" :icon="Delete" link @click="handleDelete(row)">
              删除
            </el-button>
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
          @size-change="fetchProducts"
          @current-change="fetchProducts"
        />
      </div>
    </div>

    <!-- ========== 新增/编辑商品 抽屉 ========== -->
    <el-drawer
      v-model="dialogVisible"
      :title="editingProduct.id ? '编辑商品' : '新增商品'"
      size="600px"
      :close-on-click-modal="false"
      destroy-on-close
    >
      <el-form
        ref="formRef"
        :model="editingProduct"
        :rules="formRules"
        label-width="90px"
      >
        <el-form-item label="商品名称" prop="name">
          <el-input v-model="editingProduct.name" placeholder="请输入商品名称" />
        </el-form-item>
        <el-form-item label="商品价格" prop="price">
          <el-input-number
            v-model="editingProduct.price"
            :min="0.01"
            :precision="2"
            :step="1"
            placeholder="请输入价格"
            style="width: 100%"
          />
        </el-form-item>
        <el-form-item label="促销价格">
          <el-input-number v-model="editingProduct.promotionPrice" :min="0" :precision="2" placeholder="选填" style="width:100%" />
        </el-form-item>
        <el-form-item label="商品库存" prop="stock">
          <el-input-number
            v-model="editingProduct.stock"
            :min="0"
            :step="1"
            placeholder="请输入库存"
            style="width: 100%"
          />
        </el-form-item>
        <el-form-item label="商品分类" prop="categoryId">
          <el-select v-model="editingProduct.categoryId" placeholder="请选择分类" style="width: 100%">
            <!-- 分类改为从 /admin/categories 动态读取，在分类管理页新建的分类这里就能选到 -->
            <el-option
              v-for="c in categoryOptions"
              :key="c.id"
              :label="c.name"
              :value="c.id"
            />
          </el-select>
        </el-form-item>
        <el-form-item label="朝代风格">
          <el-input v-model="editingProduct.dynasty" placeholder="如：唐、宋、明" />
        </el-form-item>
        <el-form-item label="面料材质">
          <el-input v-model="editingProduct.fabric" placeholder="如：真丝、棉麻、雪纺" />
        </el-form-item>

        <!-- 封面图 -->
        <el-form-item label="封面图" prop="coverImage">
          <div class="upload-row">
            <el-input v-model="editingProduct.coverImage" placeholder="封面图URL，或点击右侧上传" />
            <el-upload :show-file-list="false" accept=".jpg,.jpeg,.png,.gif,.webp" :http-request="handleCoverUpload">
              <el-button :loading="uploading" plain>上传</el-button>
            </el-upload>
          </div>
          <el-image v-if="editingProduct.coverImage" :src="normalizeImageUrl(editingProduct.coverImage)" fit="cover" class="cover-preview">
            <template #error><div class="img-fallback">图片加载失败</div></template>
          </el-image>
        </el-form-item>

        <!-- 详情描述 -->
        <el-form-item label="商品详情">
          <el-input v-model="editingProduct.description" type="textarea" :rows="4" placeholder="支持 HTML 的详情描述" />
        </el-form-item>

        <!-- 主图列表 -->
        <el-form-item label="轮播主图">
          <div class="image-list-editor">
            <div v-for="(img, i) in editingProduct.mainImages" :key="'m' + i" class="image-row">
              <el-input v-model="editingProduct.mainImages[i]" placeholder="主图URL" />
              <el-button type="danger" link @click="editingProduct.mainImages.splice(i, 1)">移除</el-button>
            </div>
            <div class="upload-row">
              <el-button plain :icon="Plus" @click="editingProduct.mainImages.push('')">添加主图</el-button>
              <el-upload :show-file-list="false" accept=".jpg,.jpeg,.png,.gif,.webp" :http-request="handleMainUpload">
                <el-button :loading="uploading" plain>上传主图</el-button>
              </el-upload>
            </div>
          </div>
        </el-form-item>

        <!-- 详情图列表 -->
        <el-form-item label="详情图">
          <div class="image-list-editor">
            <div v-for="(img, i) in editingProduct.detailImages" :key="'d' + i" class="image-row">
              <el-input v-model="editingProduct.detailImages[i]" placeholder="详情图URL" />
              <el-button type="danger" link @click="editingProduct.detailImages.splice(i, 1)">移除</el-button>
            </div>
            <div class="upload-row">
              <el-button plain :icon="Plus" @click="editingProduct.detailImages.push('')">添加详情图</el-button>
              <el-upload :show-file-list="false" accept=".jpg,.jpeg,.png,.gif,.webp" :http-request="handleDetailUpload">
                <el-button :loading="uploading" plain>上传详情图</el-button>
              </el-upload>
            </div>
          </div>
        </el-form-item>

        <!-- 规格（尺码-颜色） -->
        <el-form-item label="商品规格">
          <div class="sku-editor">
            <div v-for="(sku, i) in editingProduct.skuList" :key="'s' + i" class="sku-row">
              <el-input v-model="sku.skuName" placeholder="规格名，如 S-红色" style="flex: 2" />
              <el-input-number v-model="sku.price" :min="0" :precision="2" :controls="false" placeholder="价格" style="width: 90px" />
              <el-input-number v-model="sku.stock" :min="0" :controls="false" placeholder="库存" style="width: 80px" />
              <el-button type="danger" link @click="editingProduct.skuList.splice(i, 1)">移除</el-button>
            </div>
            <el-button plain :icon="Plus" @click="editingProduct.skuList.push({ skuName: '', price: 0, stock: 0, image: '' })">添加规格</el-button>
          </div>
        </el-form-item>

        <el-form-item label="上架状态">
          <el-switch v-model="editingProduct.status" :active-value="1" :inactive-value="0" active-text="上架" inactive-text="下架" inline-prompt />
        </el-form-item>
        <el-form-item label="推荐位">
          <el-checkbox v-model="editingProduct.isHot" :true-value="1" :false-value="0">热销</el-checkbox>
          <el-checkbox v-model="editingProduct.isNew" :true-value="1" :false-value="0">新品</el-checkbox>
          <el-checkbox v-model="editingProduct.isRecommend" :true-value="1" :false-value="0">推荐</el-checkbox>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="submitLoading" @click="handleSubmit">确定</el-button>
      </template>
    </el-drawer>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Search, Refresh, Edit, Delete, Plus } from '@element-plus/icons-vue'
import { adminApi } from '@/api'
import { normalizeImageUrl } from '@/utils/image'

// ============ 搜索条件 ============
const searchKeyword = ref('')
const searchCategory = ref('')
const searchStatus = ref('')
const searchMinPrice = ref(null)
const searchMaxPrice = ref(null)

// 表格勾选的行（用于批量删除）
const selectedRows = ref([])
function handleSelectionChange(rows) { selectedRows.value = rows || [] }

// ============ 商品列表 ============
const productList = ref([])
const loading = ref(false)

// ============ 分类选项（用于搜索筛选与编辑弹窗的下拉）============
// 从 /admin/categories 动态获取，与「分类管理」页共用同一份数据源
const categoryOptions = ref([])

async function fetchCategoryOptions() {
  try {
    const res = await adminApi.getCategories()
    if (res && res.code === 200) {
      const data = res.data
      categoryOptions.value = Array.isArray(data) ? data : (data?.records || data?.list || [])
    }
  } catch {
    // 错误由请求拦截器处理；获取失败时下拉为空，不影响其他功能
  }
}

// ============ 分页信息 ============
const pagination = reactive({
  page: 1,
  pageSize: 10,
  total: 0
})

// ============ 编辑抽屉 ============
const dialogVisible = ref(false)
const submitLoading = ref(false)
const uploading = ref(false)
const formRef = ref(null)
const editingProduct = reactive({
  id: null,
  name: '',
  price: 0,
  stock: 0,
  coverImage: '',
  categoryId: null,
  promotionPrice: 0,
  dynasty: '',
  fabric: '',
  description: '',
  status: 1,
  isHot: 0,
  isNew: 0,
  isRecommend: 0,
  // 主图 / 详情图 / 规格（尺码-颜色）
  mainImages: [],
  detailImages: [],
  skuList: []
})

// 编辑表单验证规则
const formRules = {
  name: [{ required: true, message: '请输入商品名称', trigger: 'blur' }],
  price: [{ required: true, message: '请输入价格', trigger: 'blur' }],
  stock: [{ required: true, message: '请输入库存', trigger: 'blur' }],
  coverImage: [{ required: true, message: '请输入封面图URL', trigger: 'blur' }],
  categoryId: [{ required: true, message: '请选择分类', trigger: 'change' }]
}

// ============ 方法 ============

/**
 * 获取商品列表（带分页和搜索）
 */
async function fetchProducts() {
  loading.value = true
  try {
    const params = {
      page: pagination.page,
      size: pagination.pageSize,
      keyword: searchKeyword.value,
      categoryId: searchCategory.value
    }
    if (searchStatus.value !== '' && searchStatus.value !== undefined) params.status = searchStatus.value
    if (searchMinPrice.value !== null && searchMinPrice.value !== undefined && searchMinPrice.value !== '') params.minPrice = searchMinPrice.value
    if (searchMaxPrice.value !== null && searchMaxPrice.value !== undefined && searchMaxPrice.value !== '') params.maxPrice = searchMaxPrice.value
    const res = await adminApi.getProducts(params)
    if (res.code === 200) {
      productList.value = res.data.records || []
      pagination.total = res.data.total || 0
    }
  } catch {
    // 错误由请求拦截器处理
  } finally {
    loading.value = false
  }
}

/**
 * 搜索按钮点击
 */
function handleSearch() {
  pagination.page = 1
  fetchProducts()
}

/**
 * 重置搜索条件
 */
function handleReset() {
  searchKeyword.value = ''
  searchCategory.value = ''
  searchStatus.value = ''
  searchMinPrice.value = null
  searchMaxPrice.value = null
  pagination.page = 1
  fetchProducts()
}

/**
 * 格式化价格
 */
function formatPrice(price) {
  if (price === null || price === undefined) return '--'
  return Number(price).toFixed(2)
}

/**
 * 切换商品上下架状态
 */
// 正在切换中的商品 id 集合：防止连点造成并发请求互相覆盖（界面与库不一致）
const togglingIds = ref(new Set())

async function handleToggleStatus(row) {
  if (togglingIds.value.has(row.id)) return
  togglingIds.value.add(row.id)
  try {
    // 必须用专用的上架/下架接口。
    // PUT /admin/products/:id 是 13 列全量 UPDATE，只带 { status } 会把
    // name / category_id / price 写成 NULL，触发 NOT NULL 约束 → 永远返回"修改失败"。
    const res = row.status === 1
      ? await adminApi.shelveProduct(row.id)
      : await adminApi.unshelveProduct(row.id)
    if (res && res.code === 200) {
      ElMessage.success(row.status === 1 ? '已上架' : '已下架')
      fetchProducts()
    } else {
      // 切换失败则回退状态
      row.status = row.status === 1 ? 0 : 1
    }
  } catch {
    // 失败信息已由响应拦截器提示，这里只回退开关状态
    row.status = row.status === 1 ? 0 : 1
  } finally {
    togglingIds.value.delete(row.id)
  }
}

/**
 * 打开编辑 Dialog（新增或编辑）
 */
async function handleEdit(row) {
  if (row) {
    Object.assign(editingProduct, {
      id: row.id,
      name: row.name || '',
      price: Number(row.price) || 0,
      stock: row.stock || 0,
      coverImage: row.cover_image ? normalizeImageUrl(row.cover_image) : '',
      categoryId: row.category_id || null,
      promotionPrice: Number(row.promotion_price) || 0,
      dynasty: row.dynasty || '',
      fabric: row.fabric || '',
      // 原样保留，提交时回传（见 handleSubmit 注释）
      description: row.description || '',
      status: row.status === 0 ? 0 : 1,
      isHot: row.is_hot ? 1 : 0,
      isNew: row.is_new ? 1 : 0,
      isRecommend: row.is_recommend ? 1 : 0,
      mainImages: [],
      detailImages: [],
      skuList: []
    })
    dialogVisible.value = true
    // 列表接口不含图片与规格，编辑时再去详情接口取
    try {
      const res = await adminApi.getProductById(row.id)
      if (res && res.code === 200 && res.data) {
        const d = res.data
        editingProduct.description = d.description || ''
        const imgs = Array.isArray(d.imageList) ? d.imageList : []
        editingProduct.mainImages = imgs.filter((x) => Number(x.type) !== 2).map((x) => normalizeImageUrl(x.image_url))
        editingProduct.detailImages = imgs.filter((x) => Number(x.type) === 2).map((x) => normalizeImageUrl(x.image_url))
        editingProduct.skuList = (d.skuList || []).map((s) => ({
          skuName: s.sku_name || '',
          price: Number(s.price) || 0,
          stock: Number(s.stock) || 0,
          image: s.image || ''
        }))
      }
    } catch {
      // 错误由拦截器处理
    }
  } else {
    dialogVisible.value = true
    editingProduct.id = null
    editingProduct.name = ''
    editingProduct.price = 0
    editingProduct.stock = 0
    editingProduct.coverImage = ''
    editingProduct.categoryId = null
    editingProduct.promotionPrice = 0
    editingProduct.dynasty = ''
    editingProduct.fabric = ''
    editingProduct.description = ''
    editingProduct.status = 1
    editingProduct.isHot = 0
    editingProduct.isNew = 0
    editingProduct.isRecommend = 0
    editingProduct.mainImages = []
    editingProduct.detailImages = []
    editingProduct.skuList = []
  }
}

// ============ 图片上传 ============
async function handleCoverUpload(options) {
  uploading.value = true
  try {
    const res = await adminApi.uploadFile(options.file)
    if (res && res.code === 200 && res.data && res.data.url) {
      editingProduct.coverImage = res.data.url
      ElMessage.success('封面上传成功')
    }
  } catch {} finally { uploading.value = false }
}

async function handleMainUpload(options) {
  uploading.value = true
  try {
    const res = await adminApi.uploadFile(options.file)
    if (res && res.code === 200 && res.data && res.data.url) {
      editingProduct.mainImages.push(res.data.url)
      ElMessage.success('主图上传成功')
    }
  } catch {} finally { uploading.value = false }
}

async function handleDetailUpload(options) {
  uploading.value = true
  try {
    const res = await adminApi.uploadFile(options.file)
    if (res && res.code === 200 && res.data && res.data.url) {
      editingProduct.detailImages.push(res.data.url)
      ElMessage.success('详情图上传成功')
    }
  } catch {} finally { uploading.value = false }
}

/**
 * 提交编辑表单
 */
async function handleSubmit() {
  // 表单验证
  const valid = await formRef.value?.validate().catch(() => false)
  if (!valid) return

  submitLoading.value = true
  try {
    const data = {
      name: editingProduct.name,
      price: editingProduct.price,
      stock: editingProduct.stock,
      coverImage: normalizeImageUrl(editingProduct.coverImage),
      categoryId: editingProduct.categoryId,
      promotionPrice: editingProduct.promotionPrice,
      dynasty: editingProduct.dynasty,
      fabric: editingProduct.fabric,
      // 后端是全量 UPDATE，这些字段必须回传，否则会被写成 NULL
      description: editingProduct.description,
      status: editingProduct.status,
      isHot: editingProduct.isHot,
      isNew: editingProduct.isNew,
      isRecommend: editingProduct.isRecommend,
      // 规格与图片：过滤掉空白项
      mainImages: editingProduct.mainImages.map((s) => normalizeImageUrl(String(s || '').trim())).filter(Boolean),
      detailImages: editingProduct.detailImages.map((s) => normalizeImageUrl(String(s || '').trim())).filter(Boolean),
      skuList: editingProduct.skuList
        .filter((s) => String(s.skuName || '').trim())
        .map((s) => ({
          skuName: String(s.skuName).trim(),
          price: Number(s.price) || 0,
          stock: Number(s.stock) || 0,
          image: s.image || ''
        }))
    }

    let res
    if (editingProduct.id) {
      // 编辑
      res = await adminApi.updateProduct(editingProduct.id, data)
    } else {
      // 新增
      res = await adminApi.createProduct(data)
    }

    if (res.code === 200) {
      ElMessage.success(editingProduct.id ? '更新成功' : '新增成功')
      dialogVisible.value = false
      fetchProducts()
    } else {
      ElMessage.error(res.message || '操作失败')
    }
  } catch {
    // 异常由请求拦截器处理
  } finally {
    submitLoading.value = false
  }
}

/**
 * 删除商品
 */
function handleDelete(row) {
  ElMessageBox.confirm(
    `确定要删除商品「${row.name}」吗？此操作不可恢复。`,
    '删除确认',
    { confirmButtonText: '确定删除', cancelButtonText: '取消', type: 'warning' }
  ).then(async () => {
    try {
      const res = await adminApi.deleteProduct(row.id)
      if (res.code === 200) {
        ElMessage.success('删除成功')
        fetchProducts()
      } else {
        ElMessage.error(res.message || '删除失败')
      }
    } catch {
      // 异常已由拦截器处理
    }
  }).catch(() => {
    // 用户取消删除
  })
}

/**
 * 批量删除商品（软删除，勾选多行后使用）
 */
function handleBatchDelete() {
  if (!selectedRows.value.length) return
  ElMessageBox.confirm(
    `确定要删除选中的 ${selectedRows.value.length} 件商品吗？此操作不可恢复。`,
    '批量删除确认',
    { confirmButtonText: '确定删除', cancelButtonText: '取消', type: 'warning' }
  ).then(async () => {
    try {
      const ids = selectedRows.value.map((r) => r.id)
      const res = await adminApi.batchDeleteProducts(ids)
      if (res && res.code === 200) {
        ElMessage.success('删除成功')
        selectedRows.value = []
        fetchProducts()
      }
    } catch {
      // 异常已由拦截器处理
    }
  }).catch(() => {})
}

// ============ 页面加载 ============
onMounted(() => {
  fetchProducts()
  fetchCategoryOptions()
})
</script>

<style scoped>
.pagination-wrap {
  display: flex;
  justify-content: flex-end;
  margin-top: 16px;
}

.price-text {
  font-weight: 600;
  color: var(--color-primary);
}

.no-image {
  color: var(--color-text-placeholder);
  font-size: 12px;
}

.price-cell {
  display: flex;
  flex-direction: column;
  align-items: center;
}

.price-current {
  font-weight: 600;
  color: var(--color-danger);
}

.price-original {
  font-size: 12px;
  color: var(--color-text-secondary);
  text-decoration: line-through;
}

/* 抽屉里的上传、图片列表、规格编辑 */
.upload-row {
  display: flex;
  gap: 8px;
  align-items: center;
  width: 100%;
}

.upload-row .el-input {
  flex: 1;
}

.cover-preview {
  width: 100%;
  height: 130px;
  margin-top: 8px;
  border-radius: var(--radius-base);
}

.img-fallback {
  width: 100%;
  height: 100%;
  display: flex;
  align-items: center;
  justify-content: center;
  background: var(--color-bg-card);
  color: var(--color-text-placeholder);
  font-size: 12px;
}

.image-list-editor,
.sku-editor {
  display: flex;
  flex-direction: column;
  gap: 8px;
  width: 100%;
}

.image-row {
  display: flex;
  gap: 8px;
  align-items: center;
}

.image-row .el-input {
  flex: 1;
}

.sku-row {
  display: flex;
  gap: 8px;
  align-items: center;
}
</style>
