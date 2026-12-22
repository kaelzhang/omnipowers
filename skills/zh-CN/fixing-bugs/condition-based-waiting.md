# 按条件等待

> 本文中全大写的规范关键词 MUST、MUST NOT、REQUIRED、SHALL、SHALL NOT、SHOULD、SHOULD NOT、RECOMMENDED、MAY、OPTIONAL 按 BCP 14（RFC 2119、RFC 8174）解释，且仅在全大写时具有规范含义。

`waitFor` — 带超时上限的轮询函数，反复读取最新状态直至谓词成立或超时报错：

```text
function waitFor(condition, description, timeout = 5s, interval = 10ms):
    deadline = now() + timeout
    loop:
        if condition() is truthy: return its value
        if now() > deadline: fail("timed out waiting for " + description)
        sleep(interval)
```

- 测试等待异步状态就绪（`sleep(50)`、`wait(2s)`）时 → 你 MUST 轮询真正关心的可观察条件，而非休眠任意时长。
- 实现条件轮询时 → 你 MUST 设置带点名条件失败消息的超时上限，MUST 在每次循环内部读取最新状态，且 MUST NOT 在进入循环前缓存状态。
- 选择轮询间隔时 → 你 SHOULD 采用适中间隔（约 10ms）而非无休眠空转，仅在被观察系统的响应延迟要求更慢或更快节奏时调整。
- 被测行为本身就是时序（debounce、throttle、周期触发次数）时 → 你 MUST 先等待触发条件就绪，再按已知配置间隔计算等待时长而非猜测，并用注释写明时长依据。
