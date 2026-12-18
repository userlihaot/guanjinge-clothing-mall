<template>
  <div class="profile-page page-container">
    <h1 class="page-title">个人中心</h1>

    <div class="profile-layout">
      <!-- ==================== 左侧菜单 ==================== -->
      <div class="profile-sidebar">
        <div class="user-info-card">
          <div class="user-avatar-section">
            <el-avatar :size="72" :src="userStore.avatar || undefined" class="avatar">
              {{ userStore.nickname.charAt(0) }}
            </el-avatar>
            <h3 class="ui-name">{{ userStore.nickname }}</h3>
          </div>
          <div class="ui-stats">
            <div class="stat-item" @click="activeMenu = 'orders'">
              <span class="stat-num">{{ orderCount }}</span>
              <span class="stat-label">全部订单</span>
            </div>
            <div class="stat-item" @click="$router.push('/cart')">
              <span class="stat-num">{{ cartStore.totalItems }}</span>
              <span class="stat-label">购物车</span>
            </div>
            <div class="stat-item">
              <span class="stat-num">{{ favoriteCount }}</span>
              <span class="stat-label">收藏</span>
            </div>
          </div>
        </div>

        <el-menu
          :default-active="activeMenu"
          class="profile-menu"
          @select="handleMenuSelect"
        >
          <el-menu-item index="orders">
            <el-icon><Document /></el-icon>我的订单
          </el-menu-item>
          <el-menu-item index="profile">
            <el-icon><User /></el-icon>个人资料
          </el-menu-item>
          <el-menu-item index="password">
            <el-icon><Lock /></el-icon>修改密码
          </el-menu-item>
          <el-menu-item index="address">
            <el-icon><Location /></el-icon>收货地址
          </el-menu-item>
          <el-menu-item index="favorites">
            <el-icon><Star /></el-icon>我的收藏
          </el-menu-item>
          <el-menu-item index="myreviews">
            <el-icon><ChatDotRound /></el-icon>我的评价
          </el-menu-item>
          <el-menu-item index="coupons">
            <el-icon><Ticket /></el-icon>优惠券
          </el-menu-item>
          <el-menu-item index="footprint">
            <el-icon><View /></el-icon>浏览足迹
          </el-menu-item>
          <el-menu-item index="refunds">
            <el-icon><Money /></el-icon>我发起的退款
          </el-menu-item>
        </el-menu>
      </div>

      <!-- ==================== 右侧内容区 ==================== -->
      <div class="profile-content">
        <!-- 我的订单（快捷跳转） -->
        <div v-if="activeMenu === 'orders'" class="content-card">
          <h3 class="content-title">最近订单</h3>
          <div v-if="recentOrders.length > 0" class="recent-orders">
            <div v-for="order in recentOrders" :key="order.order_no" class="ro-item">
              <div class="ro-header">
                <span class="ro-no">订单号：{{ order.order_no }}</span>
                <span class="ro-status">{{ statusText(order.status) }}</span>
              </div>
              <div class="ro-amount">
                &yen;{{ Number(order.real_amount).toFixed(2) }}
              </div>
              <div class="ro-time">{{ order.create_time }}</div>
            </div>
            <el-button type="primary" link @click="$router.push('/orders')">查看全部订单</el-button>
          </div>
          <el-empty v-else description="暂无订单" />
        </div>

        <!-- 个人资料编辑 -->
        <div v-if="activeMenu === 'profile'" class="content-card">
          <h3 class="content-title">个人资料</h3>
          <el-form :model="profileForm" label-width="80px" class="profile-form">
            <el-form-item label="用户名">
              <el-input v-model="profileForm.username" disabled />
            </el-form-item>
            <el-form-item label="昵称">
              <el-input v-model="profileForm.nickname" placeholder="请输入昵称" maxlength="20" />
            </el-form-item>
            <el-form-item label="头像">
              <div class="avatar-upload-row">
                <el-avatar :size="56" :src="profileForm.avatar || undefined">
                  {{ (profileForm.nickname || '用').charAt(0) }}
                </el-avatar>
                <el-upload
                  :show-file-list="false"
                  accept=".jpg,.jpeg,.png,.gif,.webp"
                  :http-request="handleAvatarUpload"
                >
                  <el-button :loading="avatarUploading" plain>上传头像</el-button>
                </el-upload>
                <span class="avatar-tip">支持 jpg/png/gif/webp，不超过 10MB</span>
              </div>
            </el-form-item>
            <el-form-item label="手机号">
              <el-input v-model="profileForm.phone" placeholder="请输入手机号" maxlength="11" />
            </el-form-item>
            <el-form-item label="性别">
              <el-radio-group v-model="profileForm.gender">
                <el-radio value="male">男</el-radio>
                <el-radio value="female">女</el-radio>
                <el-radio value="other">保密</el-radio>
              </el-radio-group>
            </el-form-item>
            <el-form-item label="生日">
              <el-date-picker
                v-model="profileForm.birthday"
                type="date"
                placeholder="选择日期"
                format="YYYY/MM/DD"
                value-format="YYYY-MM-DD"
              />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" :loading="saving" @click="handleSaveProfile">保存修改</el-button>
            </el-form-item>
          </el-form>
        </div>

        <!-- 修改密码 -->
        <div v-if="activeMenu === 'password'" class="content-card">
          <h3 class="content-title">修改密码</h3>
          <el-form :model="passwordForm" label-width="100px" ref="passwordFormRef" class="profile-form">
            <el-form-item label="原密码" required>
              <el-input v-model="passwordForm.oldPassword" type="password" show-password placeholder="请输入原密码" />
            </el-form-item>
            <el-form-item label="新密码" required>
              <el-input v-model="passwordForm.newPassword" type="password" show-password placeholder="请输入新密码（6-20位）" />
            </el-form-item>
            <el-form-item label="确认新密码" required>
              <el-input v-model="passwordForm.confirmPassword" type="password" show-password placeholder="请再次输入新密码" />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" :loading="changingPwd" @click="handleChangePassword">确认修改</el-button>
            </el-form-item>
          </el-form>
        </div>

        <!-- 收货地址管理 -->
        <div v-if="activeMenu === 'address'" class="content-card">
          <div class="content-header">
            <h3 class="content-title">收货地址</h3>
            <el-button type="primary" size="small" @click="showAddAddress = true">
              <el-icon><Plus /></el-icon>新增地址
            </el-button>
          </div>
          <div v-if="addressList.length > 0" class="address-items">
            <div v-for="addr in addressList" :key="addr.id" class="addr-card">
              <div class="addr-top">
                <span class="addr-contact">{{ addr.receiverName || addr.receiver_name }} {{ addr.receiverPhone || addr.receiver_phone }}</span>
                <span v-if="addr.isDefault || addr.is_default" class="addr-default">默认</span>
              </div>
              <p class="addr-full">{{ addr.province }}{{ addr.city }}{{ addr.district }} {{ addr.detail }}</p>
              <div class="addr-actions">
                <el-button link type="primary" size="small" @click="editAddress(addr)">编辑</el-button>
                <el-popconfirm title="确定删除该地址吗？" @confirm="handleDeleteAddress(addr.id)">
                  <template #reference>
                    <el-button link type="danger" size="small">删除</el-button>
                  </template>
                </el-popconfirm>
                <el-button v-if="!addr.isDefault" link type="warning" size="small" @click="handleSetDefault(addr.id)">
                  设为默认
                </el-button>
              </div>
            </div>
          </div>
          <el-empty v-else description="暂无收货地址" />
        </div>

        <!-- 优惠券 -->
        <div v-if="activeMenu === 'coupons'" class="content-card">
          <!-- 可领取的优惠券 -->
          <h3 class="content-title">领券中心</h3>
          <div v-if="availableCoupons.length > 0" class="coupon-section">
            <div v-for="c in availableCoupons" :key="c.id" class="coupon-card">
              <div class="cc-left">
                <span class="cc-value">
                  <template v-if="c.type === 2">{{ c.reduce_amount }}折</template>
                  <template v-else>¥{{ c.reduce_amount }}</template>
                </span>
                <span class="cc-condition" v-if="c.full_amount > 0">满{{ c.full_amount }}可用</span>
                <span class="cc-condition" v-else>无门槛</span>
              </div>
              <div class="cc-right">
                <p class="cc-name">{{ c.name }}</p>
                <p class="cc-desc">{{ c.description || '' }}</p>
                <p class="cc-expire">有效期至 {{ c.end_time?.slice(0, 10) }}</p>
              </div>
              <el-button type="primary" size="small" @click="handleReceiveCoupon(c)">
                立即领取
              </el-button>
            </div>
          </div>
          <el-empty v-else description="暂无可领取的优惠券" :image-size="60" />

          <!-- 分隔 -->
          <el-divider />

          <!-- 我的优惠券 -->
          <h3 class="content-title">我的优惠券</h3>
          <div v-if="myCoupons.length > 0" class="coupon-section">
            <div v-for="c in myCoupons" :key="c.id" class="coupon-card" :class="{ used: c.status !== 1 }">
              <div class="cc-left">
                <span class="cc-value" :class="{ 'cc-used': c.status !== 1 }">
                  <template v-if="c.type === 2">{{ c.reduce_amount }}折</template>
                  <template v-else>¥{{ c.reduce_amount }}</template>
                </span>
                <span class="cc-condition" v-if="c.full_amount > 0">满{{ c.full_amount }}可用</span>
                <span class="cc-condition" v-else>无门槛</span>
              </div>
              <div class="cc-right">
                <p class="cc-name">{{ c.name }}</p>
                <p class="cc-desc">{{ c.description || '' }}</p>
                <p class="cc-expire">有效期至 {{ c.end_time?.slice(0, 10) }}</p>
              </div>
              <el-tag :type="c.status === 1 ? 'success' : c.status === 2 ? 'info' : 'danger'" size="small">
                {{ c.status === 1 ? '已领取' : c.status === 2 ? '已使用' : '已过期' }}
              </el-tag>
            </div>
          </div>
          <el-empty v-else description="还没有领取优惠券，去领券中心看看吧" :image-size="60" />
        </div>

        <!-- 我的收藏 -->
        <div v-if="activeMenu === 'favorites'" class="content-card">
          <h3 class="content-title">我的收藏</h3>
          <div v-if="favorites.length > 0" class="fav-list">
            <div v-for="item in favorites" :key="item.id" class="fav-item" @click="$router.push(`/product/${item.id}`)">
              <div class="fav-img">
                <img :src="item.cover_image || item.product_image || item.image || defaultImg" :alt="item.name || item.product_name" />
              </div>
              <div class="fav-info">
                <p class="fav-name">{{ item.name || item.product_name }}</p>
                <p class="fav-price">&yen;{{ item.promotion_price || item.price }}</p>
              </div>
              <el-button link type="danger" size="small" @click.stop="handleRemoveFavorite(item)">取消收藏</el-button>
            </div>
          </div>
          <el-empty v-else description="暂无收藏" />
        </div>

        <!-- 浏览足迹 -->
        <div v-if="activeMenu === 'footprint'" class="content-card">
          <h3 class="content-title">浏览足迹</h3>
          <div v-if="footprints.length > 0" class="fav-list">
            <div v-for="item in footprints" :key="item.id" class="fav-item" @click="$router.push(`/product/${item.id}`)">
              <div class="fav-img">
                <img :src="item.cover_image || defaultImg" :alt="item.name" />
              </div>
              <div class="fav-info">
                <p class="fav-name">{{ item.name }}</p>
                <p class="fav-price">&yen;{{ item.promotion_price || item.price }}</p>
              </div>
            </div>
          </div>
          <el-empty v-else description="暂无浏览足迹" />
        </div>

        <!-- 我的评价 -->
        <div v-if="activeMenu === 'myreviews'" class="content-card">
          <h3 class="content-title">我的评价</h3>
          <div v-if="myReviews.length > 0" class="my-review-list">
            <div v-for="rv in myReviews" :key="rv.id" class="my-review-item">
              <div class="mr-head">
                <span class="mr-product">{{ rv.product_name }}</span>
                <el-tag size="small" :type="rv.is_audited === 1 ? 'success' : (rv.is_audited === 2 ? 'danger' : 'warning')">
                  {{ rv.is_audited === 1 ? '已通过' : (rv.is_audited === 2 ? '已驳回' : '待审核') }}
                </el-tag>
              </div>
              <div class="mr-star">
                <el-rate :model-value="rv.star" disabled size="small" />
              </div>
              <div class="mr-content">{{ rv.content }}</div>
              <div v-if="rv.is_audited === 2 && rv.reject_reason" class="mr-reject">驳回原因：{{ rv.reject_reason }}</div>
              <div class="mr-time">{{ rv.create_time }}</div>
            </div>
          </div>
          <el-empty v-else description="暂无评价" />
        </div>
      </div>
    </div>

    <!-- 新增/编辑地址弹窗 -->
    <el-dialog v-model="showAddAddress" :title="editingAddress ? '编辑地址' : '新增收货地址'" width="500px" destroy-on-close>
      <el-form :model="addressForm" label-width="80px">
        <el-form-item label="收货人" required>
          <el-input v-model="addressForm.receiverName" placeholder="请输入收货人姓名" />
        </el-form-item>
        <el-form-item label="手机号" required>
          <el-input v-model="addressForm.receiverPhone" placeholder="请输入手机号" maxlength="11" />
        </el-form-item>
        <el-form-item label="所在地区" required>
          <el-input v-model="addressForm.region" placeholder="省/市/区" />
        </el-form-item>
        <el-form-item label="详细地址" required>
          <el-input v-model="addressForm.detail" placeholder="街道/楼栋/门牌号" />
        </el-form-item>
        <el-form-item label="设为默认">
          <el-switch v-model="addressForm.isDefault" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="showAddAddress = false">取消</el-button>
        <el-button type="primary" @click="handleSaveAddress">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { Document, User, Lock, Location, Star, Plus, Ticket, View, Money, ChatDotRound } from '@element-plus/icons-vue'
import { ElMessage } from 'element-plus'
import { useUserStore } from '@/stores/user'
import { useCartStore } from '@/stores/cart'
import { orderApi, addressApi, favoriteApi, couponApi, footprintApi, fileApi, reviewApi } from '@/api'

const router = useRouter()
const userStore = useUserStore()
const cartStore = useCartStore()

const defaultImg = 'data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iMzAwIiBoZWlnaHQ9IjMwMCIgeG1sbnM9Imh0dHA6Ly93d3cudzMub3JnLzIwMDAvc3ZnIj48cmVjdCB3aWR0aD0iMzAwIiBoZWlnaHQ9IjMwMCIgZmlsbD0iI0ZERjVFRCIvPjx0ZXh0IHg9IjUwJSIgeT0iNTAlIiBmb250LWZhbWlseT0ic2VyaWYiIGZvbnQtc2l6ZT0iMjAiIGZpbGw9IiNEOEE1NzQiIHRleHQtYW5jaG9yPSJtaWRkbGUiIGR5PSIuM2VtIj7op4Lpm4zplos8L3RleHQ+PC9zdmc+'

// 当前激活菜单
const activeMenu = ref('orders')

// 统计数据
const orderCount = ref(0)
const favoriteCount = ref(0)

// 最近订单
const recentOrders = ref([])

// 个人资料（字段名与后端 /api/user/profile 保持一致：手机号是 phone）
const saving = ref(false)
const profileForm = reactive({
  username: '',
  nickname: '',
  phone: '',
  gender: 'other',
  birthday: '',
  avatar: '',
})

const avatarUploading = ref(false)

// 上传头像：成功后把地址填入表单，保存资料时一并提交
async function handleAvatarUpload(options) {
  avatarUploading.value = true
  try {
    const res = await fileApi.upload(options.file)
    if (res && res.code === 200 && res.data && res.data.url) {
      profileForm.avatar = res.data.url
      ElMessage.success('头像已上传，点击"保存修改"后生效')
    }
  } catch {
    // 错误由拦截器提示
  } finally {
    avatarUploading.value = false
  }
}

// 后端 gender 存的是 TINYINT（0-未知 1-男 2-女），单选框用的是字符串，两个方向都要转
const GENDER_TINTY_TO_TEXT = { 0: 'other', 1: 'male', 2: 'female' }

// 修改密码
const changingPwd = ref(false)
const passwordFormRef = ref(null)
const passwordForm = reactive({
  oldPassword: '',
  newPassword: '',
  confirmPassword: '',
})

// 地址管理
const addressList = ref([])
const showAddAddress = ref(false)
const editingAddress = ref(null)
const addressForm = reactive({
  receiverName: '',
  receiverPhone: '',
  region: '',
  detail: '',
  isDefault: false,
})

// 收藏列表
const favorites = ref([])
// 浏览足迹
const footprints = ref([])

// 菜单切换
function handleMenuSelect(index) {
  if (index === 'refunds') {
    router.push('/refunds')
    return
  }
  activeMenu.value = index
  if (index === 'orders') {
    fetchRecentOrders()
  } else if (index === 'profile') {
    loadProfile()
  } else if (index === 'address') {
    fetchAddressList()
  } else if (index === 'favorites') {
    fetchFavorites()
  } else if (index === 'coupons') {
    fetchCoupons()
  } else if (index === 'footprint') {
    fetchFootprints()
  } else if (index === 'myreviews') {
    fetchMyReviews()
  }
}

// 我的评价
const myReviews = ref([])
async function fetchMyReviews() {
  try {
    const res = await reviewApi.getMyReviews({ page: 1, size: 20 })
    const data = res?.data
    myReviews.value = Array.isArray(data) ? data : (data?.records || [])
  } catch {
    myReviews.value = []
  }
}

// 获取浏览足迹
async function fetchFootprints() {
  try {
    const res = await footprintApi.getList({ page: 1, size: 20 })
    const data = res?.data
    footprints.value = Array.isArray(data) ? data : (data?.records || [])
  } catch {
    footprints.value = []
  }
}

// 状态文字
function statusText(status) {
  const map = { 0: '待付款', 1: '待发货', 2: '待收货', 3: '已完成', 4: '已取消', 5: '退款中', 6: '已退款' }
  return map[status] || '-'
}

// 获取最近订单
async function fetchRecentOrders() {
  try {
    const res = await orderApi.getList({ page: 1, size: 5 })
    const data = res.data || res
    recentOrders.value = (data.records || data.list || (Array.isArray(data) ? data : [])).slice(0, 5)
    orderCount.value = data.total || recentOrders.value.length
  } catch {
    recentOrders.value = []
  }
}

// 拉取最新个人资料再回填表单。
// 登录接口只返回 token/昵称/头像，用户名、手机号、性别、生日要靠 GET /user/profile 才有，
// 所以进个人中心必须先请求一次，否则表单永远是空的。
async function loadProfile() {
  await userStore.fetchUserInfo()
  initProfileForm()
}

// 初始化个人资料表单
function initProfileForm() {
  const user = userStore.userInfo || {}
  profileForm.username = user.username || ''
  profileForm.nickname = user.nickname || ''
  // 接口返回的字段是 phone（历史代码误用了 mobile，导致手机号一直显示为空）
  profileForm.phone = user.phone || user.mobile || ''
  profileForm.gender = GENDER_TINTY_TO_TEXT[Number(user.gender)] || 'other'
  // 生日可能被序列化成 ISO 字符串，只取日期部分
  profileForm.birthday = user.birthday ? String(user.birthday).slice(0, 10) : ''
  profileForm.avatar = user.avatar || ''
}

// 保存个人资料
async function handleSaveProfile() {
  // 手机号不在后端时校验，这里先给出即时反馈
  if (profileForm.phone && !/^1\d{10}$/.test(profileForm.phone)) {
    ElMessage.warning('请输入 11 位手机号')
    return
  }
  saving.value = true
  try {
    await userStore.updateUserInfo({
      nickname: profileForm.nickname,
      phone: profileForm.phone,
      gender: profileForm.gender,
      birthday: profileForm.birthday || null,
      avatar: profileForm.avatar || '',
    })
    // 用后端回传的最新资料回填表单（性别数字转文字、生日截断等都在 initProfileForm 里统一处理）
    initProfileForm()
    ElMessage.success('个人资料更新成功')
  } catch (error) {
    console.error('更新失败:', error)
  } finally {
    saving.value = false
  }
}

// 修改密码
async function handleChangePassword() {
  if (!passwordForm.oldPassword || !passwordForm.newPassword || !passwordForm.confirmPassword) {
    ElMessage.warning('请填写完整密码信息')
    return
  }
  if (passwordForm.newPassword !== passwordForm.confirmPassword) {
    ElMessage.warning('两次输入的新密码不一致')
    return
  }
  if (passwordForm.newPassword.length < 6) {
    ElMessage.warning('新密码长度至少6位')
    return
  }
  changingPwd.value = true
  try {
    await userStore.changePassword({
      oldPassword: passwordForm.oldPassword,
      newPassword: passwordForm.newPassword,
    })
    ElMessage.success('密码修改成功')
    passwordForm.oldPassword = ''
    passwordForm.newPassword = ''
    passwordForm.confirmPassword = ''
  } catch (error) {
    console.error('修改密码失败:', error)
  } finally {
    changingPwd.value = false
  }
}

// 获取地址列表
async function fetchAddressList() {
  try {
    const res = await addressApi.getList()
    const data = res.data || res
    const rawList = Array.isArray(data) ? data : data.records || data.list || []
    // 后端返回的是 snake_case（receiver_name / receiver_phone / is_default），
    // 这里统一成前端用的驼峰字段，否则编辑时表单会空白、默认地址也会判断错
    addressList.value = rawList.map((addr) => ({
      ...addr,
      receiverName: addr.receiverName || addr.receiver_name || '',
      receiverPhone: addr.receiverPhone || addr.receiver_phone || '',
      isDefault: !!(addr.isDefault || addr.is_default),
    }))
  } catch {
    addressList.value = []
  }
}

// 编辑地址
function editAddress(addr) {
  editingAddress.value = addr
  addressForm.receiverName = addr.receiverName || addr.receiver_name || ''
  addressForm.receiverPhone = addr.receiverPhone || addr.receiver_phone || ''
  addressForm.region = [addr.province, addr.city, addr.district].filter(Boolean).join('/')
  addressForm.detail = addr.detail || ''
  addressForm.isDefault = !!(addr.isDefault || addr.is_default)
  showAddAddress.value = true
}

// 保存地址
async function handleSaveAddress() {
  if (!addressForm.receiverName || !addressForm.receiverPhone || !addressForm.region || !addressForm.detail) {
    ElMessage.warning('请填写完整地址信息')
    return
  }
  try {
    const data = {
      receiverName: addressForm.receiverName,
      receiverPhone: addressForm.receiverPhone,
      province: addressForm.region.split('/')[0] || '',
      city: addressForm.region.split('/')[1] || '',
      district: addressForm.region.split('/')[2] || '',
      detail: addressForm.detail,
      isDefault: addressForm.isDefault ? 1 : 0,
    }
    if (editingAddress.value) {
      await addressApi.update({ ...data, id: editingAddress.value.id })
    } else {
      await addressApi.add(data)
    }
    ElMessage.success(editingAddress.value ? '地址更新成功' : '地址添加成功')
    showAddAddress.value = false
    editingAddress.value = null
    resetAddressForm()
    fetchAddressList()
  } catch (error) {
    console.error('保存地址失败:', error)
  }
}

// 删除地址
async function handleDeleteAddress(id) {
  try {
    await addressApi.remove(id)
    ElMessage.success('地址已删除')
    fetchAddressList()
  } catch (error) {
    console.error('删除地址失败:', error)
  }
}

// 设为默认
async function handleSetDefault(id) {
  try {
    await addressApi.setDefault(id)
    ElMessage.success('已设为默认地址')
    fetchAddressList()
  } catch (error) {
    console.error('设置默认失败:', error)
  }
}

function resetAddressForm() {
  addressForm.receiverName = ''
  addressForm.receiverPhone = ''
  addressForm.region = ''
  addressForm.detail = ''
  addressForm.isDefault = false
}

// 获取收藏列表
async function fetchFavorites() {
  try {
    const res = await favoriteApi.getList({ page: 1, size: 20 })
    const data = res.data || res
    favorites.value = data.records || data.list || (Array.isArray(data) ? data : [])
    favoriteCount.value = data.total !== undefined ? data.total : favorites.value.length
  } catch {
    favorites.value = []
  }
}

// 取消收藏
async function handleRemoveFavorite(item) {
  try {
    await favoriteApi.toggle(item.product_id || item.productId || item.id)
    ElMessage.success('已取消收藏')
    fetchFavorites()
  } catch (error) {
    console.error('取消收藏失败:', error)
  }
}

// ========== 优惠券 ==========
const availableCoupons = ref([])
const myCoupons = ref([])

// 获取可领取的优惠券和我的优惠券
async function fetchCoupons() {
  try {
    const [availRes, myRes] = await Promise.all([
      couponApi.getAvailable(),
      couponApi.getMyCoupons(),
    ])
    const availData = availRes.data || availRes
    availableCoupons.value = Array.isArray(availData) ? availData : (availData.records || availData.list || [])
    const myData = myRes.data || myRes
    myCoupons.value = Array.isArray(myData) ? myData : (myData.records || myData.list || [])
  } catch {
    availableCoupons.value = []
    myCoupons.value = []
  }
}

// 领取优惠券
async function handleReceiveCoupon(coupon) {
  try {
    await couponApi.receive(coupon.id)
    ElMessage.success('领取成功！')
    fetchCoupons()
  } catch {
    // handled by interceptor
  }
}

onMounted(() => {
  fetchRecentOrders()
  // 个人资料是默认展示的分页，进页面就拉一次最新数据
  loadProfile()
})
</script>

<style scoped>
.profile-layout {
  display: flex;
  gap: var(--spacing-lg);
  align-items: flex-start;
}

/* 左侧 */
.profile-sidebar {
  width: 240px;
  flex-shrink: 0;
}

.user-info-card {
  background: linear-gradient(135deg, var(--color-primary), var(--color-accent-dark));
  border-radius: var(--radius-base);
  padding: var(--spacing-xl) var(--spacing-lg);
  margin-bottom: var(--spacing-md);
  color: #fff;
  text-align: center;
}

.avatar {
  background: rgba(255, 255, 255, 0.2);
  color: #fff;
  font-size: 28px;
  margin-bottom: var(--spacing-sm);
}

.ui-name {
  font-size: 18px;
  font-weight: 600;
  margin-bottom: var(--spacing-md);
}

.ui-stats {
  display: flex;
  justify-content: space-around;
  border-top: 1px solid rgba(255, 255, 255, 0.2);
  padding-top: var(--spacing-md);
}

.stat-item {
  cursor: pointer;
  transition: opacity 0.3s;
}

.stat-item:hover {
  opacity: 0.8;
}

.stat-num {
  display: block;
  font-size: 22px;
  font-weight: 700;
}

.stat-label {
  display: block;
  font-size: 12px;
  opacity: 0.85;
}

.profile-menu {
  border-radius: var(--radius-base);
  border: 1px solid var(--color-border-light);
}

/* 右侧内容 */
.profile-content {
  flex: 1;
  min-width: 0;
}

.content-card {
  background: var(--color-bg-white);
  border-radius: var(--radius-base);
  padding: var(--spacing-lg);
  min-height: 300px;
}

.content-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: var(--spacing-md);
}

.content-title {
  font-size: 18px;
  font-weight: 600;
  color: var(--color-text-primary);
  margin-bottom: var(--spacing-lg);
}

.profile-form {
  max-width: 450px;
}

/* 最近订单 */
.recent-orders {
  display: flex;
  flex-direction: column;
  gap: var(--spacing-md);
}

.ro-item {
  padding: var(--spacing-md);
  border: 1px solid var(--color-border-light);
  border-radius: var(--radius-base);
  transition: box-shadow 0.3s;
}

.ro-item:hover {
  box-shadow: var(--shadow-light);
}

.ro-header {
  display: flex;
  justify-content: space-between;
  margin-bottom: 4px;
}

.ro-no {
  font-size: 13px;
  font-family: monospace;
  color: var(--color-text-secondary);
}

.ro-status {
  font-size: 13px;
  color: var(--color-primary);
}

.ro-amount {
  font-size: 18px;
  font-weight: 700;
  color: #C0392B;
  margin-bottom: 2px;
}

.ro-time {
  font-size: 12px;
  color: var(--color-text-placeholder);
}

/* 地址卡片 */
.address-items {
  display: flex;
  flex-direction: column;
  gap: var(--spacing-md);
}

.addr-card {
  border: 1px solid var(--color-border-light);
  border-radius: var(--radius-base);
  padding: var(--spacing-md);
}

.addr-top {
  display: flex;
  align-items: center;
  gap: var(--spacing-sm);
  margin-bottom: 4px;
}

.addr-contact {
  font-weight: 600;
  color: var(--color-text-primary);
}

.addr-default {
  font-size: 11px;
  color: var(--color-primary);
  border: 1px solid var(--color-primary);
  border-radius: 3px;
  padding: 0 4px;
}

.addr-full {
  font-size: 13px;
  color: var(--color-text-secondary);
  margin-bottom: var(--spacing-sm);
}

.addr-actions {
  display: flex;
  gap: var(--spacing-sm);
}

/* 收藏列表 */
.fav-list {
  display: flex;
  flex-direction: column;
  gap: var(--spacing-md);
}

.fav-item {
  display: flex;
  gap: var(--spacing-md);
  align-items: center;
  padding: var(--spacing-md);
  border: 1px solid var(--color-border-light);
  border-radius: var(--radius-base);
  cursor: pointer;
  transition: box-shadow 0.3s;
}

.fav-item:hover {
  box-shadow: var(--shadow-light);
}

.fav-img {
  width: 60px;
  height: 75px;
  border-radius: var(--radius-small);
  overflow: hidden;
  flex-shrink: 0;
  background: #FDF5ED;
}

.fav-img img {
  width: 100%;
  height: 100%;
  object-fit: cover;
}

.fav-info {
  flex: 1;
}

.fav-name {
  font-size: 14px;
  color: var(--color-text-primary);
}

.fav-price {
  font-size: 16px;
  font-weight: 700;
  color: #C0392B;
  margin-top: 4px;
}

/* ========== 优惠券 ========== */
.coupon-section {
  display: flex;
  flex-direction: column;
  gap: var(--spacing-md);
}

.coupon-card {
  display: flex;
  align-items: center;
  gap: var(--spacing-md);
  padding: var(--spacing-md);
  border: 1px solid var(--color-border-light);
  border-radius: var(--radius-base);
  transition: box-shadow 0.3s;
}

.coupon-card:hover { box-shadow: var(--shadow-light); }
.coupon-card.used { opacity: 0.6; }

.cc-left {
  display: flex;
  flex-direction: column;
  align-items: center;
  min-width: 70px;
  flex-shrink: 0;
  padding-right: var(--spacing-md);
  border-right: 1px dashed var(--color-border-light);
}

.cc-value {
  font-size: 20px;
  font-weight: 700;
  color: #C0392B;
}

.cc-value.cc-used { color: var(--color-text-placeholder); }

.cc-condition {
  font-size: 11px;
  color: var(--color-text-placeholder);
  margin-top: 2px;
}

.cc-right { flex: 1; }

.cc-name {
  font-size: 14px;
  font-weight: 600;
  color: var(--color-text-primary);
}

.cc-desc {
  font-size: 12px;
  color: var(--color-text-secondary);
  margin-top: 2px;
}

.cc-expire {
  font-size: 11px;
  color: var(--color-text-placeholder);
  margin-top: 2px;
}

.avatar-upload-row {
  display: flex;
  align-items: center;
  gap: 12px;
  flex-wrap: wrap;
}

.avatar-tip {
  font-size: 12px;
  color: var(--color-text-secondary);
}

/* 我的评价 */
.my-review-list {
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.my-review-item {
  background: var(--color-bg-card);
  border-radius: var(--radius-base);
  padding: 12px 14px;
}

.mr-head {
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.mr-product { font-size: 14px; font-weight: 600; color: var(--color-text-primary); }
.mr-star { margin: 4px 0; }
.mr-content { font-size: 14px; color: var(--color-text-regular); line-height: 1.7; }
.mr-reject { font-size: 12px; color: var(--color-danger); margin-top: 4px; }
.mr-time { font-size: 12px; color: var(--color-text-secondary); margin-top: 4px; }

@media (max-width: 768px) {
  .profile-layout {
    flex-direction: column;
  }

  .profile-sidebar {
    width: 100%;
  }
}
</style>
