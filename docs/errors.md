# 报错对照表 · 详细版

README 里的表是速查，这里讲为什么。

---

## x509 certificate signed by unknown authority

**看起来像：** 证书有问题、被中间人、梯子干扰。

**实际是：** 这台 Windows 的根证书库太旧，不认苹果用来签名开发者镜像的那条链。

**怎么绕：** 不走 go-ios 自己的挂载，改用 pymobiledevice3：

```powershell
pip install -U pymobiledevice3
python -m pymobiledevice3 mounter auto-mount
```

挂上之后再跑 `phone-harness up`。

**别做的事：** 关掉梯子、装证书、改 hosts。都不相关。

---

## 手机名带中文，进程直接崩

**实际是：** 底层用 GBK 处理设备名，中文会编出乱码，后面每一步都跟着崩。

**怎么绕：** 设置 → 通用 → 关于本机 → 名称，改成纯英文，比如 `iphone171`。改完重新插一次数据线。

---

## ios.exe 不存在

**实际是：** 装 go-ios 时 postinstall 没跑，所以没有生成可执行文件。

**怎么绕：**

```powershell
npm i -g go-ios --allow-scripts=go-ios
```

`--allow-scripts` 必须带，而且值要写成 `go-ios`。

---

## npm 被拦，提示执行策略

**实际是：** Windows 默认禁止运行未签名的脚本。

**怎么绕：**

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

只影响当前用户，不用管理员权限。

---

## mcp-proxy.exe 找不到

**实际是：** 它不在 SideTap 目录里，而是跟着 Python 装进了 Scripts 目录。

常见位置：

```
C:\Users\<用户名>\AppData\Local\Python\pythoncore-3.14-64\Scripts\
```

**怎么绕：** 把那个目录加进 PATH，或者启动时写全路径。

---

## 8081 端口被占

**实际是：** 上次的进程没关干净。

**怎么绕：**

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\stop.ps1
```

还不行就查是谁占着：

```powershell
Get-NetTCPConnection -LocalPort 8081 -State Listen | Select-Object OwningProcess
```

---

## 连上了，但点微信没反应

**实际是：** WDA 在微信这种有反调试的 App 上会卡住，三十秒左右才恢复。抖音的视频流也一样，点了没反应。

**怎么绕：** 这是已知限制，本仓库不解决。

已知的两条绕路方向（都还没验证完整）：

1. ESP32 烧蓝牙 HID，走系统层的键鼠通道
2. 换用基于无障碍树的方案（例如 Poki），按元素定位而不是按坐标

---

## 连不上手机

按这个顺序查：

1. 手机和电脑在同一个 WiFi 吗
2. 数据线插紧了吗，手机上点过「信任此电脑」吗
3. 镜像挂上了吗（重跑挂镜像那一步）
4. IP 对不对（`ipconfig | findstr IPv4`，路由器重启会变）
5. 防火墙有没有拦 8081

---

## 七天后图标变灰

**实际是：** 免费签名到期。

**怎么绕：** 用同一个 Apple ID 重新签一遍。环境不用重装。
