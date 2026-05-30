# TTE Mizar Z7

基于微相科技 Mizar Z7 (XC7Z020) 开发板的时间触发以太网 (Time-Triggered Ethernet, TTE) 端系统 FPGA 实现，遵循 SAE AS6802 与 ECSS-E-ST-50-16C 标准。

## 项目概述

本项目在 Zynq-7000 SoC 上采用 PS-PL 协同架构实现 TTE 端系统：

- **PL 侧**：实现 TTE 协议实时处理引擎，包括时钟同步、流量调度、冗余管理、MAC 子层处理等核心功能
- **PS 侧**：运行 Linux 操作系统，负责配置管理、诊断数据收集和非实时任务

### 核心特性

- 三种流量类别支持：时间触发 (TT)、速率受限 (RC)、尽力而为 (BE)
- 时钟同步角色可配置：同步主站 (SM)、压缩主站 (CM)、同步客户端 (SC)
- 双通道 RGMII 千兆以太网接口，支持冗余
- AXI-Lite 主机接口，PS 通过 M_AXI_GP0 配置与控制
- 协议控制帧 (PCF) 处理与透明时钟
- 集群检测 (Clique Detection) 与收敛函数
- 基于调度表的 TT 流量调度
- RC 流量令牌桶监管
- 完整的同步与流量诊断

## 目录结构

```
tte_mizar_z7/
├── rtl/                       # RTL 源码 (SystemVerilog)
│   ├── tte_defs.sv            # 全局参数与寄存器地址定义
│   ├── clock_sync/            # 时钟同步模块
│   │   ├── sync_master_fsm.sv         # 同步主站状态机
│   │   ├── compression_master_fsm.sv  # 压缩主站状态机
│   │   ├── sync_client_fsm.sv         # 同步客户端状态机
│   │   ├── pcf_handler.sv             # PCF 帧处理
│   │   ├── convergence_function.sv    # 收敛函数
│   │   ├── transparent_clock.sv       # 透明时钟
│   │   ├── clique_detection.sv        # 集群检测
│   │   ├── local_clock_adjust.sv      # 本地时钟校正
│   │   └── sync_role_config.sv        # 同步角色配置
│   ├── traffic_sched/         # 流量调度模块
│   │   ├── tt_scheduler.sv            # TT 调度器
│   │   ├── rc_policer.sv              # RC 流量监管
│   │   ├── be_handler.sv              # BE 流量处理
│   │   ├── schedule_table.sv          # 调度表
│   │   └── integration_cycle_counter.sv # 集成周期计数器
│   ├── mac_sublayer/          # MAC 子层处理
│   │   ├── frame_classifier.sv        # 帧分类器
│   │   ├── frame_parser.sv            # 帧解析
│   │   ├── frame_assembler.sv         # 帧组装
│   │   ├── vl_processor.sv            # 虚拟链路处理
│   │   └── crc_engine.sv              # CRC 校验引擎
│   ├── redundancy/            # 冗余管理
│   │   ├── tt_redundancy.sv           # TT 冗余管理
│   │   ├── rc_redundancy.sv           # RC 冗余管理
│   │   └── channel_manager.sv         # 通道管理
│   ├── host_if/               # 主机接口
│   │   ├── axi_lite_regs.sv           # AXI-Lite 寄存器
│   │   ├── rx_data_path.sv            # 接收数据通路
│   │   └── tx_data_path.sv            # 发送数据通路
│   ├── phy_if/                # PHY 接口
│   │   ├── rgmii_rx.sv                # RGMII 接收
│   │   ├── rgmii_tx.sv                # RGMII 发送
│   │   └── mdio_if.sv                 # MDIO 接口
│   ├── timestamp/             # 精确时间戳
│   │   └── precise_timestamp.sv
│   ├── clocking/              # 时钟管理
│   │   └── mmcm_wrapper.sv            # MMCM 封装
│   ├── diagnostics/           # 诊断模块
│   │   ├── sync_diagnostics.sv        # 同步诊断
│   │   ├── traffic_diagnostics.sv     # 流量诊断
│   │   └── error_management.sv        # 错误管理
│   ├── util/                  # 通用工具
│   │   ├── fifo_sync.sv               # 同步 FIFO
│   │   ├── odd_even_merge_sort.sv     # 奇偶归并排序
│   │   ├── led_status.sv              # LED 状态指示
│   │   └── key_control.sv             # 按键控制
│   ├── sim/                   # 仿真支持
│   │   ├── tte_top_sim.sv             # 仿真顶层
│   │   └── xil_sim_stubs.sv           # Xilinx 仿真桩
│   └── top/                   # 顶层模块
│       ├── pl_tte_engine.sv           # PL TTE 引擎
│       └── tte_top.sv                 # 系统顶层
├── constraints/               # 约束文件
│   ├── mizar_z7.xdc                   # 主约束文件
│   └── mizar_z7_ch1_emio.xdc         # 通道1 EMIO 约束
├── sw/                        # 软件部分
│   ├── driver/                # Linux 内核驱动
│   │   ├── tte_driver.c               # 驱动实现
│   │   ├── tte_driver.h               # 驱动头文件 (ioctl 定义)
│   │   └── Makefile
│   ├── lib/                   # 用户空间库
│   │   ├── tte_lib.c                  # 库实现
│   │   ├── tte_lib.h                  # 库 API
│   │   └── Makefile
│   ├── tools/                 # 配置工具
│   │   ├── tte_config.c               # 配置工具
│   │   ├── tte_frame_builder.py       # 帧构建脚本 (Python)
│   │   └── Makefile
│   ├── config/                # 配置示例
│   │   └── schedule_example.json      # 调度表配置示例
│   └── devicetree/            # 设备树
│       └── tte_overlay.dts            # TTE 设备树覆盖
├── tb/                        # 测试平台
│   └── cocotb/                # Cocotb 验证
│       ├── test_clock_sync.py         # 时钟同步测试
│       ├── test_convergence.py        # 收敛函数测试
│       ├── test_frame_classifier.py   # 帧分类器测试
│       ├── test_traffic_scheduler.py  # 流量调度测试
│       ├── test_redundancy.py         # 冗余管理测试
│       ├── test_tte_top.py            # 顶层集成测试
│       ├── test_pl_engine.py          # PL 引擎测试
│       ├── run_sim.py                 # 仿真运行脚本
│       └── Makefile
├── scripts/                   # 构建/仿真脚本
│   ├── vivado_build.tcl               # Vivado 综合与实现
│   ├── vivado_sim.tcl                 # Vivado 仿真
│   └── sdk_build.tcl                  # SDK 构建 (FSBL + 应用)
├── doc/                       # 参考文档
│   ├── TTE_FPGA_Design_Scheme.md      # TTE FPGA 设计方案
│   ├── TTE_MizarZ7_Design_Scheme.md   # Mizar Z7 专用设计方案
│   ├── SAE-AS-6802-2011-en.pdf        # SAE AS6802 标准
│   ├── ECSS-E-ST-50-16C(30September2021).pdf  # ECSS 标准
│   └── TTEthernet_Technical-Whitepaper_TTTech.pdf  # TTE 技术白皮书
├── build/                     # 构建输出
├── Makefile                   # 主构建文件
└── fusesoc.core               # FuseSoC 核心描述
```

## 硬件平台

| 项目 | 规格 |
|------|------|
| 开发板 | 微相科技 Mizar Z7 |
| 主芯片 | XC7Z020-1CLG400C (Zynq-7000 SoC) |
| PS 处理器 | 双核 ARM Cortex-A9 @ 667MHz |
| PL 逻辑资源 | 53,200 LUTs / 106,400 FFs |
| PL BRAM | 4.9Mb (140 个 BRAM18K) |
| DDR3 | 1GB |
| 板载以太网 | RTL8211E (RGMII, 通道0) |
| 扩展接口 | JP1/JP2 (PL Bank34/35, 可扩展通道1/2) |
| PL 时钟 | 50MHz (H16) |

## 系统架构

```
┌─────────────────────────────────────────────────────────────┐
│                    Mizar Z7 TTE 端系统                       │
├──────────────────────────┬──────────────────────────────────┤
│    PS 侧 (ARM A9)       │      PL 侧 (FPGA 逻辑)           │
│                          │                                  │
│  ┌──────────────────┐   │  ┌────────────────────────────┐  │
│  │ TTE 配置管理应用  │   │  │   TTE 协议实时处理引擎      │  │
│  │ - 调度表加载      │   │  │                            │  │
│  │ - VL 配置管理     │◄─┼─►│  ┌──────────┐ ┌─────────┐ │  │
│  │ - 诊断数据收集    │   │  │  │时钟同步   │ │流量调度  │ │  │
│  └────────┬─────────┘   │  │  │SM/CM/SC  │ │TT/RC/BE │ │  │
│           │              │  │  └──────────┘ └─────────┘ │  │
│  ┌────────┴─────────┐   │  │  ┌──────────┐ ┌─────────┐ │  │
│  │ Linux 操作系统     │   │  │  │冗余管理   │ │MAC子层  │ │  │
│  │ - TTE 字符设备驱动 │   │  │  │多通道冗余 │ │帧分类   │ │  │
│  │ - TCP/IP 协议栈   │   │  │  └──────────┘ └─────────┘ │  │
│  └────────┬─────────┘   │  └────────────────────────────┘  │
│           │              │               │                   │
│  ┌────────┴─────────┐   │  ┌────────────┴───────────────┐  │
│  │ PS 外设           │   │  │ PHY 接口 (RGMII × 2)       │  │
│  │ GEM0 → 通道0 MAC │   │  │ 通道0: 板载 RTL8211E       │  │
│  └──────────────────┘   │  │ 通道1: 扩展口 PHY           │  │
│                          │  └────────────────────────────┘  │
└──────────────────────────┴──────────────────────────────────┘
```

## 快速开始

### 前置条件

- Vivado 2020.1+ (综合与实现)
- FuseSoC (RTL 组织与仿真)
- Verilator 或 Icarus Verilog (仿真)
- Cocotb (验证框架)
- Python 3.7+ (帧构建工具)
- ARM 交叉编译工具链 (软件构建)
- Linux 内核源码 (驱动编译)

### 仿真

运行单个模块测试：

```bash
make sim-clock-sync      # 时钟同步测试
make sim-traffic         # 流量调度测试
make sim-frame           # 帧分类器测试
make sim-convergence     # 收敛函数测试
make sim-redundancy      # 冗余管理测试
make sim-top             # 顶层集成测试
```

运行全部仿真：

```bash
make sim-all
```

RTL 代码检查：

```bash
make lint
```

### FPGA 构建

使用 Vivado TCL 脚本构建：

```bash
make vivado-build
```

使用 FuseSoC 综合：

```bash
make synth
```

SDK 构建 (FSBL + 应用)：

```bash
make sdk-build
```

### 软件构建

```bash
make driver              # 构建内核驱动
make lib                 # 构建用户空间库
make tools               # 构建配置工具
make sw-all              # 构建全部软件
```

## 寄存器映射

TTE 引擎通过 AXI-Lite 接口暴露配置与状态寄存器，基地址 `0x43C00000`：

| 偏移地址 | 寄存器名 | 功能 |
|----------|----------|------|
| 0x0000 | REG_TTE_CTRL | TTE 控制寄存器 (使能/复位/启停同步) |
| 0x0004 | REG_TTE_STATUS | TTE 状态寄存器 |
| 0x0008 | REG_SYNC_CTRL | 同步控制寄存器 |
| 0x000C | REG_SYNC_STATUS | 同步状态寄存器 |
| 0x0010 | REG_SYNC_ROLE | 同步角色配置 |
| 0x0014 | REG_SYNC_DOMAIN | 同步域配置 |
| 0x0018 | REG_SYNC_PRIORITY | 同步优先级 |
| 0x001C | REG_INTEGRATION_CYCLE | 集成周期号 |
| 0x0020 | REG_LOCAL_CLOCK_HI | 本地时钟高32位 |
| 0x0024 | REG_LOCAL_CLOCK_LO | 本地时钟低32位 |
| 0x0028 | REG_CLOCK_CORRECTION | 时钟校正值 |
| 0x002C | REG_PRECISION_WINDOW | 精度窗口 |
| 0x0030 | REG_MAX_TRANS_CLK | 最大透明时钟 |
| 0x0040 | REG_SCHED_CTRL | 调度控制寄存器 |
| 0x0044 | REG_SCHED_STATUS | 调度状态寄存器 |
| 0x0048 | REG_SCHED_TABLE_BASE | 调度表基地址 |
| 0x004C | REG_SCHED_TABLE_SIZE | 调度表大小 |
| 0x0050 | REG_CLUSTER_CYCLE_LEN | 集群周期长度 |
| 0x0060 | REG_REDUND_CTRL | 冗余控制寄存器 |
| 0x0064 | REG_REDUND_STATUS | 冗余状态寄存器 |
| 0x0068 | REG_CHANNEL_MASK | 通道掩码 |
| 0x0080 | REG_DIAG_SYNC_ERR | 同步错误计数 |
| 0x0084 | REG_DIAG_TT_ERR | TT 错误计数 |
| 0x0088 | REG_DIAG_RC_ERR | RC 错误计数 |
| 0x008C | REG_DIAG_CLIQUE | 集群检测事件计数 |

## 流量类别

| 类别 | CT-Marker | 优先级 | 特性 |
|------|-----------|--------|------|
| PCF | 0x891D | 最高 | 协议控制帧，时钟同步专用 |
| TT | 0xABAD | 高 | 基于调度表的确定性传输，零冲突、固定延迟 |
| RC | 0xABAE | 中 | 有界延迟与抖动，带宽预留，令牌桶监管 |
| BE | - | 低 | 标准以太网流量，无保证 |

## 时钟同步状态机

同步角色 (SM/CM/SC) 均遵循以下状态转换：

```
OFF → INIT → INTEGRATE → TENTATIVE → STABLE
                ↑              │
                └──────────────┘ (同步丢失时回退)
```

## 调度表配置

调度表以 JSON 格式配置，通过 PS 侧 `tte_config` 工具加载到 PL 调度表存储中。示例见 [schedule_example.json](sw/config/schedule_example.json)：

```json
{
    "cluster_cycle_len": 1000,
    "schedule": [
        {
            "integration_cycle": 0,
            "vl_id": 1,
            "trigger_time_ns": 100000,
            "channel_mask": 1,
            "frame_type": 0
        }
    ],
    "vl_configs": [
        {
            "vl_id": 1,
            "bag_ns": 2000000,
            "max_jitter_ns": 500000,
            "max_frame_size": 1500
        }
    ]
}
```

## 软件接口

### 内核驱动

TTE 驱动以字符设备 `/dev/tte0` 形式暴露给用户空间，支持以下 ioctl 命令：

| 命令 | 功能 |
|------|------|
| TTE_IOC_LOAD_SCHEDULE | 加载调度表 |
| TTE_IOC_GET_SYNC_STATUS | 获取同步状态 |
| TTE_IOC_SET_VL_CONFIG | 配置虚拟链路 |
| TTE_IOC_GET_DIAG | 获取诊断数据 |
| TTE_IOC_SEND_TT | 发送 TT 帧 |
| TTE_IOC_SEND_RC | 发送 RC 帧 |
| TTE_IOC_SET_SYNC_ROLE | 设置同步角色 |
| TTE_IOC_SET_SYNC_DOMAIN | 设置同步域 |
| TTE_IOC_SET_CHANNEL_MASK | 设置通道掩码 |

### 用户空间库

```c
#include "tte_lib.h"

tte_handle_t *h = tte_open("/dev/tte0");

tte_sync_status_t status;
tte_get_sync_status(h, &status);

tte_schedule_t sched = { ... };
tte_load_schedule(h, &sched);

tte_frame_t frame = { .vl_id = 1, .frame_type = TTE_FRAME_TYPE_TT, ... };
tte_send_frame(h, &frame);

tte_close(h);
```

### 帧构建工具

Python 脚本 `tte_frame_builder.py` 可构建各类 TTE 帧：

```bash
python tte_frame_builder.py pcf --domain 0 --type integrate --cycle 1
python tte_frame_builder.py tt --vl-id 1 --payload data.bin
python tte_frame_builder.py rc --vl-id 2 --payload data.bin
```

## LED 状态指示

| LED | 含义 |
|-----|------|
| led_sync | 同步稳定指示 (STABLE 状态亮) |
| led_ch0_link | 通道0 链路状态 |
| led_ch1_link | 通道1 链路状态 |
| led_error | 错误指示 (集群检测/同步丢失) |

## 参考标准

- **SAE AS6802** - Time-Triggered Ethernet
- **ECSS-E-ST-50-16C** - SpaceWire - Time-Triggered Ethernet
- **ARINC 664 Part 7** - Avionics Full-Duplex Switched Ethernet (AFDX)
- **IEEE 802.3** - Ethernet

## 许可证

请参阅项目根目录下的许可证文件。
