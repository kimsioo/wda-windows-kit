# WDA Windows Kit

> 仓库地址：https://github.com/kimsioo/wda-windows-kit

在 Windows 上让电脑操控 iPhone：截屏、点屏、打字、开 App，还能接成 MCP 交给 AI 用。

不用 Mac，不用越狱，免费 Apple ID 就能跑，七天重签一次。

---

## 先说清楚：这不是原创

**本项目不包含任何上游项目的源码。**

真正干活的是下面这几个开源项目，本仓库只做一件事：把 Windows 上把它们串起来的那一段，连同踩过的坑，写成能照做的一份。所有命令和脚本都是按公开文档重写的。

用了出问题，先去对应项目的 issue 里找。

---

## 原项目地址

| 项目 | 地址 | 在这套里干什么 |
|---|---|---|
| **SideTap** | https://github.com/ucsandman/SideTap | 把 WDA 和一套 MCP 接口包好的开源壳，`phone-harness` 就在它里面 |
| **go-ios** | https://github.com/danielpaulus/go-ios | Windows 上跟 iOS 设备通信，提供 `ios.exe` |
| **pymobiledevice3** | https://github.com/doronz88/pymobiledevice3 | 挂开发者镜像，绕开旧根证书库那一步靠它 |
| **WebDriverAgent** | https://github.com/appium/WebDriverAgent | 苹果的测试框架，整套东西的核心 |

还有一个 `mcp-proxy`，把 SideTap 的接口转成 MCP 协议，给 AI 客户端连。它一般随 Python 装进 Scripts 目录。

---

## 组件关系

```
手机（WDA）
   ↑ go-ios
电脑（pymobiledevice3 挂镜像 → SideTap 的 phone-harness）
   ↑ mcp-proxy
AI 客户端（填 http://<IP>:8081/mcp）
```

五个东西缺一个都跑不起来。

---

## 能干什么

- 截屏
- 点屏（按坐标点、按元素点）
- 打字
- 开 App
- 读界面元素
- 通过 MCP 交给 AI 客户端调用

## 不能干什么（先说清楚）

- **微信朋友圈发布会卡三十秒左右 基础操作无误**，这是 WDA 本身的限制，不是脚本的问题
- **抖音视频流点有时不动 基础操作呢无误**，同样卡在 WDA 这一层
- 绕不过应用自己的风控
- 七天要重签一次，图标变灰就是到期了
- 不是越狱，碰不到系统

---

## 环境要求

| 东西 | 说明 |
|---|---|
| 一台 Windows | Mac 不用这套，Mac 直接 Xcode |
| 一台 iPhone | 已开开发者模式 |
| 免费 Apple ID | 七天签一次 |
| 开发者镜像 | 版本必须和 iOS 对上，脚本会自动挂 |
| 局域网 | 手机和电脑同一个 WiFi |

**不需要：** 越狱、付费开发者账号、Mac。

---

## 快速开始

### 第一步：装依赖

PowerShell 默认拦 npm 脚本，先放开执行策略：

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

装 go-ios，**必须带 `--allow-scripts`**，不带的话 postinstall 不跑，`ios.exe` 不会生成：

```powershell
npm i -g go-ios --allow-scripts=go-ios
```

装 pymobiledevice3：

```powershell
pip install -U pymobiledevice3
```

克隆 SideTap：

```powershell
git clone https://github.com/ucsandman/SideTap.git
```

### 第二步：手机那边

1. 设置 → 隐私与安全性 → 开发者模式 → 打开 → 重启 → 确认
2. 数据线连电脑，第一次在手机上点「信任此电脑」
3. **手机名改成纯英文**。带中文会让 GBK 编码崩掉，后面全乱

### 第三步：一键启动

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\start.ps1 -SideTapDir "C:\Tools\SideTap"
```

脚本会依次做：查 IP → 检查依赖 → 检查端口 → 挂镜像 → 起 phone-harness → 起 mcp-proxy，最后把 MCP 地址打出来。

看到这一行就是好了：

```
MCP 地址：http://192.168.x.x:8081/mcp
```

### 第四步：连 AI 客户端

把上面那个地址填进你的 MCP 客户端，传输方式选 `streamable-http`。

---

## 手动起（不想用脚本）

顺序错了会一路报错，按这个顺序来。

**1. 查 IP**

```powershell
ipconfig | findstr IPv4
```

记下 `192.168.x.x`。**这个 IP 会变**，路由器重启就可能换。

**2. 挂开发者镜像**

```powershell
python -m pymobiledevice3 mounter auto-mount
```

挂成功才有下一步。

**3. 起 phone-harness**（在 SideTap 目录里）

```powershell
.\phone-harness up
```

**4. 起 mcp-proxy**（另开一个窗口）

```powershell
mcp-proxy.exe --host 0.0.0.0 --port 8081 --allowed-host 192.168.x.x:8081
```

注意 `--allowed-host` 要带端口。

**5. 连**

```
http://192.168.x.x:8081/mcp
```

---

## 报错对照表

| 报错 | 真实原因 | 怎么办 |
|---|---|---|
| `x509 certificate signed by unknown authority` | 这台 Windows 的根证书库太旧，**不是梯子的问题** | 先跑 `pymobiledevice3 mounter auto-mount` |
| 手机名带中文，进程直接崩 | GBK 编码 | 手机名改成纯英文 |
| `mounter` 报找不到 | 镜像没挂上 | 重跑挂镜像那一步 |
| 8081 端口被占，proxy 起不来 | 上次没关干净 | 跑 `scripts\stop.ps1`，或换端口 |
| `ios.exe` 不存在 | 装 go-ios 时没加 `--allow-scripts` | 重装，加参数 |
| npm 被拦，提示执行策略 | PowerShell 默认限制 | `Set-ExecutionPolicy RemoteSigned` |
| `mcp-proxy.exe` 找不到 | 它常不在 SideTap 目录 | 在 Python 的 `Scripts` 目录下，加进 PATH |
| 连上了但发布不了微信朋友圈 | WDA 本身的限制 | 已知问题，没法修 |

更详细的解释见 [docs/errors.md](docs/errors.md)。

---

## 七天到期怎么办

免费签名的 App 七天后失效，手机上图标变灰。

重新用同一个 Apple ID 签一遍就行，**不用重装环境**。到期前windows上Sideloadly会有提示，别等到用的时候才发现。

---

## 拔插过数据线之后

每次拔插，`phone-harness up` 要重跑一次。

IP 变了的话，`--allowed-host` 和 MCP 地址都要跟着改。这就是为什么脚本每次启动都重新查一次 IP。

---

## IP 变了怎么办

路由器一重启，局域网 IP 就可能换。两个办法。

**一、给电脑一个固定 IP：用 Tailscale。**

电脑和手机都装 Tailscale，登同一个账号。电脑会拿到一个 100.x 的地址，路由器怎么重启都不变。我们的是 `100.95.10.20`。

把 `--allowed-host` 和 MCP 地址都换成这个：

```powershell
mcp-proxy.exe --host 0.0.0.0 --port 8081 --allowed-host 100.95.10.20:8081
```

```
http://100.95.10.20:8081/mcp
```

这样以后不管路由器怎么换 IP，地址都不用改。

**二、用脚本每次重查。**

`scripts\start.ps1` 每次都先 ipconfig 查一遍，自动填进 `--allowed-host`，不用手改。

---

## 为什么不用 Mac

SideTap 走的是 go-ios 那条路，签名和通信都不依赖 Xcode。代价是麻烦：镜像要手动挂、证书库要绕、手机名不能用中文。

Mac 上直接 Xcode 跑 WDA，这些都没有。所以：**有 Mac 就用 Mac，没 Mac 才用这套。**

---

## 致谢

这套流程不是我们发明的，是把下面这些项目和它们的文档串起来，补上 Windows 这一段：

- [SideTap](https://github.com/ucsandman/SideTap)：WDA + MCP 的开源壳，这套流程的地基
- [go-ios](https://github.com/danielpaulus/go-ios)：Windows 上跟 iOS 设备通信的关键
- [pymobiledevice3](https://github.com/doronz88/pymobiledevice3)：挂开发者镜像，绕开旧证书库
- [WebDriverAgent](https://github.com/appium/WebDriverAgent)：苹果的测试框架，整套东西的核心
- 以及一路上在 issue、博客、论坛里留下报错和解决办法的人

如果上面哪位的许可要求在这里保留声明而没做到，提个 issue，我们补。

---

## 免责声明

**只在你自己的设备、你自己的网络上用。**

用它操作别人的手机、绕过应用风控、抓取他人数据，后果自己承担，与本项目作者无关。

本项目不保证任何环境的可用性。iOS 升级、SideTap 更新、苹果政策变化都可能让这套东西直接失效。

---

## 许可

MIT，见 [LICENSE](LICENSE)。

---

Miso and Kian · 2026