/**
 * 把图片地址规范成前端可访问的路径。
 *
 * 管理端手动填写时可能填成磁盘路径，例如：
 *   backend\public\image\xxx.webp
 *   backend/public/image/xxx.jpg
 *   public/image/xxx.jpg
 *   image/xxx.jpg
 * 浏览器不能直接访问这些路径，这里统一转成 /image/xxx。
 * uploads 同理转成 /uploads/xxx。http(s) 外链与已规范的路径原样返回。
 */
export function normalizeImageUrl(v) {
  if (v === undefined || v === null) return v
  const s = String(v).trim()
  if (!s) return ''
  if (/^https?:\/\//i.test(s)) return s
  if (/^data:image\//i.test(s)) return s

  // \ 统一成 /
  let p = s.replace(/\\/g, '/')

  // 去掉可能带上的 backend/public、public 等前缀
  const imgIdx = p.indexOf('public/image/')
  if (imgIdx !== -1) return '/image/' + p.slice(imgIdx + 'public/image/'.length)
  if (p.startsWith('image/')) return '/' + p
  const upIdx = p.indexOf('uploads/')
  if (upIdx !== -1) return '/' + p.slice(upIdx)

  return p
}
