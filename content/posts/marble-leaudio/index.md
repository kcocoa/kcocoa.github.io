+++
title = "红米 Note 12 Turbo/POCO F5 如何支持 LE Audio"
description = "通过强行兼容的方式，为我的红米手机兼容 LE Audio(LC3)。需要 Root 权限"
date = 2026-10-20
draft = false

[taxonomies]
categories = ["android"]
tags = ["android", "leaudio", "bluetooth", "qualcomm", "kernelsu"]

[extra]
lang = "zh"

categorized = true # posts can be categorized
+++

红米的 [Redmi Note 12 Turbo / Xiaomi POCO F5](https://www.gsmarena.com/xiaomi_redmi_note_12_turbo-12181.php) 是23年发布的搭载高通骁龙 7+gen2 的手机，商品页是不支持 LE Audio 的，不过手机硬件上似乎具备相关能力。  
最近到了妄想天使的耳机，支持使用 LC3 编码。哪个[男孩](https://en.wikipedia.org/wiki/Little_Boy)不想尝试一些新奇的玩意儿呢？让我们试试LEAudio吧。  

<!-- more -->

开源地址见 [GitHub](https://github.com/kcocoa/marble_leaudio_fix)

对手机的各种 hacking 全部由 AI 完成，咱也不了解 Android 底层。可能存在错误。略略略

## 成果展示

在双耳 LC3 连接下，可以达到最大 248kbps 的连接速率，非常稳定。  
耳机播放的功能是正常的，音频没有卡顿之类的情况。  
走的是软件编码，硬件 offload 有一些其他问题。

![](music.webp)

不过水月雨耳机的控制功能似乎有些问题，这是耳机固件的问题，那就没法解决啦：D。

## 简单介绍

### 什么是蓝牙低功耗音频（LE Audio）？  
蓝牙低功耗音频是运行在低功耗蓝牙（BLE）的音频栈（废话）。相较于之前的传统蓝牙，能提供低延迟、低功耗、高质量的音频服务。LC3 是 LE Audio 的音频编码器之一、强制标准。  
因此，如果你的手机、耳机介绍页标明了 LC3 协议，基本上就说明其支持 LE Audio 了。
> 为什么是基本上？因为你会遇到的问题包括但不限于耳机 LC3 可能需要手动开启，耳机 LC3 需要单独连接，手机有蓝牙白名单，固件实现有问题无法使用等。

参见：[ADI 对 LE Audio 的介绍](https://www.analog.com/en/resources/design-notes/the-basics-of-bluetooth-le-audio.html), [LE Audio 术语表](https://jishuzhan.net/article/2039580101783326721)

### 为什么需要 LE Audio？  
~~因为折腾就是乐趣。~~

### 我的手机支持 LE Audio 吗？
首先要分三种情况——硬件不支持、硬件支持但是固件不支持、硬件支持且固件也支持。  
- 硬件不支持：建议更换手机
- 硬件支持且可用：建议自己试试
- 硬件支持但不可用：本文也许对你有帮助。

怎么看硬件支持呢？一般手机支持蓝牙 5.3 就可以了。  
什么是[蓝牙 5.3](https://www.bluetooth.com/bluetooth-resources/bluetooth-core-5-3-feature-enhancements/)？天哪不会吧哥们。

在软件层面，需要至少 Android 13 支持 LC3 的协议。

## 相关属性

- 手机：Redmi Note 12 Turbo / Xiaomi POCO F5 (marble, SM7475)
- 耳机：LE Audio 单播耳机；支持 LC3，确保你开启了 LC3 特性
- Root：解锁 Bootloader，且刷入 KernelSU （理论上其他管理器也可以，请你自己兼容啦）
- 元模块：hybrid_mount，使用 VFS 模式（不能用 OverlayFS 模式，原因见后文）
- 系统：LineageOS 24.0（Android 17）

## 尝试连接

首先需要能够扫描到你的蓝牙耳机。  
参照用户手册或者说明书开启你耳机的 LC3 协议。像水月雨、弱水时砂这样的小众厂商似乎很喜欢让用户下载他们的闭源软件，于是蓝牙耳机的很多功能默认是关闭的，LC3也不例外。

进入蓝牙扫描界面。一般地，低功耗蓝牙会使用不同的名称用以区分，常见的是添加一个 `-LEA` 后缀。当然如果你买了一幅[垃圾耳机](https://electronics.sony.com/audio/headphones/headband/p/wh1000xm6-b)可能不会区分这两种协议导致固件开始打架。

配对你的耳机。也许你会发现出现了两个重复的耳机名称，这是正常的。理论上你可以让一副耳机连接两个不同的设备！

配对成功后，大概会停留在这个界面。耳机虽然已经保存了，但是无法连接，因此也不太可能有音频功能。

![LEA 截图](lea-no-fix.webp)

## 许愿实现

博客原本打算这一部分内容让 AI 帮我完成的但是个人博客把最关键的部分交给AI了那我的价值怎么体现这实在是太坏了还是让我手动重新码一版吧。

anyway, Android 系统的音频栈与我们需要做的修补大概长这样：

![音频栈](le_audio_generic_stack_zh-light.svg#light)
![音频栈](le_audio_generic_stack_zh.svg#dark)

![本机音频栈](bluetooth_audio_stack_local_zh-light.svg#light)
![本机音频栈](bluetooth_audio_stack_local_zh.svg#dark)

用浅薄的系统调试思维不难发现我们应该逐层从上到下修改，越靠近底层越模糊不是吗？

1. gank 系统属性，无论如何不要让蓝牙栈直接忽略了 LE Audio 链路。
2. 给音频策略[修修补补](https://github.com/kcocoa/marble_leaudio_fix/blob/main/patch/patch_vendor_configs.py)。还是配置文件的修改，音频栈与 BLE 通过[滚木](about:blank)连接

至此总算是把音频数据送给蓝牙栈了，音频栈毕竟算是新手教程，与硬件打交道才是打开古神的大门。
由于涉及了HAL驱动，错误修改这一部分会直接导致系统崩溃[^crash]。
[^crash]: 当然是可逆的，毕竟咱只是一个普通的模块，[你关掉它](https://kernelsu.org/zh_CN/guide/rescue-from-bootloop.html#%E5%88%B7%E5%85%A5%E6%A8%A1%E5%9D%97%E5%8F%98%E7%A0%96)不就好啦。

3. 蓝牙栈把数据也给[滚木](about:blank)了。CIS 通道数据包[对 HAL 来说太新了](https://mzh.moegirl.org.cn/File:%E5%9B%9E%E5%8E%BB%E5%90%A7%E4%BD%A0%E5%A4%AA%E8%80%81%E4%BA%86.jpg)，版本要求不匹配，哦豁。显然[小卢同学](https://zh.wikipedia.org/zh-cn/%E5%8D%A2%E4%BC%9F%E5%86%B0)根本没想过让这个手机支持 LE Audio。[改个版本](https://github.com/kcocoa/marble_leaudio_fix/blob/main/patch/patch_vendor_configs.py)[加个shim](https://github.com/kcocoa/marble_leaudio_fix/blob/main/patch/bluetooth_hci_shim/BluetoothHciHook.cpp)顺手的事。
4. ISO数据包类型不匹配导致蓝牙重启。HAL：“不到啊给我[干哪来了](https://baike.baidu.com/item/%E6%88%90%E5%8D%8E%E5%A4%A7%E9%81%93/59902421)，想必是系统坏了，重置吧”。为了让它服气，需要在 HAL 驱动层直接 [gank 二进制逻辑](https://github.com/kcocoa/marble_leaudio_fix/blob/main/patch/patch_hal_binaries.sh)，LLM[伟力](https://zh.wikipedia.org/wiki/%E8%A5%BF%E5%9C%B0%E9%82%A3%E9%9D%9E)啊。

到这一步，LE Audio 从连接建立到出声的链路已经基本打通了。可是，当真如此吗？

5. I ca-n he-aar You-uuu? 音频卡顿
是的，[还有高手](https://www.qualcomm.com/)。蓝牙芯片固件有一些问题，其缓冲区过小（只有3）、数据发送时间较长，导致每秒最多只能发送 150 个包，低于耳机需要的 200 pps[^package-sending]。
[^package-sending]: LE Audio 一帧为 7.5ms / 10ms，因此每秒 133 / 100 帧；分体耳机左右耳是相对独立的设备，因此帧数需要乘2；一般设备不支持在一个蓝牙数据包里缝合多音频帧；得到 200 package per second.

这个闭源非自由固件是高通签名的，蓝牙启动时传输给蓝牙芯片。一般而言擅自修改肯定会导致蓝牙芯片直接[罢工](https://zh.wikipedia.org/zh-cn/%E7%BD%B7%E5%B7%A5)，不能这样。不过还好，睾通提供了更新的固件（`linux-firmware/qca/hpbtfw21.tlv`），修复这一个问题，只要[拉取更新](https://github.com/kcocoa/marble_leaudio_fix/blob/main/scripts/fetch_upstream_firmware.sh)就好了。问题只是如何将其覆盖上去了。

由于文件路径为 `/vendor/bt_firmware`，是一个单独挂载的VFAT分区，直接使用基于 OverlayFS 的元模块会导致挂载失败，因此不得不切换为 VFS 或者更老的 Magic Mount 了。

6. 更好的音质与奇数长度帧问题。what ru singin_

双耳默认配置是 120B 每帧，但是有更好的配置 155B 每帧。AOSP 的神必实现用的 int16 传数据，然后奇数帧就这么截·断·了？！  
当然解决方案是向下取整改成向上取整。需要[修补系统库](https://github.com/kcocoa/marble_leaudio_fix/blob/main/patch/patch_bt_jni_odd_octets.py)呢。

更离谱的是这个库在 APEX 里，开机后由系统挂载至 /apex，不是什么正经文件系统。只能尝试 VFS 的[重定向](https://github.com/kcocoa/marble_leaudio_fix/blob/main/module/post-mount.sh)方法了。

## 结论

总之在LLM的帮助下实现了一个老旧设备的 LE Audio 链路，虽然用到了很多 tricky 的方法，而且混杂了奇怪的耦合……

总之，折腾就是乐趣～~~虽然不是我在折腾~~