# 基于微相Mizar Z7(ZYNQ7020)的时间触发以太网(TTE)设计实现方案

## 文档信息

| 项目 | 内容 |
|------|------|
| 目标平台 | 微相科技 Mizar Z7 (XC7Z020-1CLG400C) |
| 标准依据 | ECSS-E-ST-50-16C (30 September 2021), SAE AS6802 |
| 适用范围 | 时间触发以太网端系统Zynq SoC实现 |
| 版本 | V2.0 - Mizar Z7专用版 |

---

## 1. 目标平台硬件资源分析

### 1.1 Mizar Z7核心资源

| 资源 | 规格 | TTE设计关联 |
|------|------|------------|
| 主芯片 | XC7Z020-1CLG400C | Zynq-7000 SoC, PS+PL协同架构 |
| PS处理器 | 双核ARM Cortex-A9 @ 667MHz | 配置管理、诊断、非实时任务 |
| PL逻辑单元 | 53,200 LUTs / 106,400 FFs | TTE协议实时处理引擎 |
| PL BRAM | 4.9Mb (140个BRAM18K) | 调度表、帧缓冲、FIFO |
| PL DSP | 220个 | 可选：时钟校正滤波 |
| DDR3 | 1GB (32-bit, 2x MT41K256M16) | PS侧：大容量帧缓冲、调度表存储 |
| QSPI Flash | 256Mbit (W25Q256FVEI) | 存储FPGA比特流和启动配置 |
| eMMC | 8GB | 存储Linux文件系统和应用程序 |

### 1.2 网络接口资源

| 接口 | 芯片 | 连接方式 | TTE用途 |
|------|------|----------|---------|
| 千兆以太网 | RTL8211E | RGMII → PS GEM0 (MIO[16:27]) | **通道0** - 主通道 |
| 扩展口JP1 | - | PL Bank34 IO (36对差分) | **通道1** - 扩展PHY |
| 扩展口JP2 | - | PL Bank35 IO (36对差分) | **通道2** - 扩展PHY |

### 1.3 时钟资源

| 时钟源 | 频率 | 引脚 | TTE用途 |
|--------|------|------|---------|
| PS系统时钟 | 33.3333MHz | E7 | PS系统启动 |
| PL用户时钟 | 50MHz | H16 | PL逻辑基准时钟 |
| MMCM/PLL生成 | 可配置 | - | 125MHz(RGMII), 200MHz(时间戳), 250MHz等 |

### 1.4 其他可用接口

| 接口 | TTE用途 |
|------|---------|
| USB-UART (CH340) | 调试串口，同步诊断输出 |
| USB Host (USB3320C) | 可选：外部配置加载 |
| SD Card | Linux启动，配置文件存储 |
| HDMI | 可选：同步状态可视化 |
| I2C EEPROM (24C32) | 存储TTE节点配置参数 |
| PL LED ×4 | 同步状态指示 |
| PL KEY ×4 | 功能控制/测试触发 |
| Wi-Fi/BT | 可选：远程监控接口 |

### 1.5 资源约束与设计挑战

| 约束 | 影响 | 应对策略 |
|------|------|----------|
| 仅1路板载千兆以太网 | 无法直接实现多通道冗余 | 通过扩展口增加PHY，或采用EMIO方案 |
| PL BRAM仅4.9Mb | 调度表和缓冲容量有限 | 大容量数据存PS DDR3，关键路径用BRAM |
| PL时钟仅50MHz | 需要更高速时钟 | MMCM生成125MHz/200MHz等 |
| XC7Z020-1速度等级 | 时序裕量较-2等级小 | 关键路径优化，适当降频 |
| 72个扩展IO | 限制可扩展的以太网通道数 | 最多增加2路RGMII PHY |

---

## 2. 系统总体架构

### 2.1 Zynq PS-PL协同架构

针对Mizar Z7的Zynq-7020 SoC特性，采用PS-PL协同设计：PL负责TTE协议的实时处理，PS负责配置管理、诊断和非实时任务。

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                        Mizar Z7 TTE端系统                                    │
├──────────────────────────────────────┬──────────────────────────────────────┤
│          PS侧 (ARM Cortex-A9)        │           PL侧 (FPGA逻辑)             │
│                                      │                                      │
│  ┌────────────────────────────┐      │  ┌──────────────────────────────┐   │
│  │  TTE配置管理应用            │      │  │  TTE协议实时处理引擎          │   │
│  │  - 调度表加载与更新         │      │  │                              │   │
│  │  - VL配置管理              │      │  │  ┌────────────────────────┐  │   │
│  │  - 同步参数配置            │      │  │  │  时钟同步模块           │  │   │
│  │  - 网络管理(SNMP)          │      │  │  │  (SM/CM/SC状态机)      │  │   │
│  │  - 诊断数据收集            │      │  │  └────────────────────────┘  │   │
│  └────────────┬───────────────┘      │  │  ┌────────────────────────┐  │   │
│               │                      │  │  │  流量调度模块           │  │   │
│  ┌────────────┴───────────────┐      │  │  │  (TT/RC/BE调度器)      │  │   │
│  │  Linux操作系统              │      │  │  └────────────────────────┘  │   │
│  │  - 设备驱动(TTE chardev)    │      │  │  ┌────────────────────────┐  │   │
│  │  - TCP/IP协议栈(BE流量)     │      │  │  │  MAC子层处理           │  │   │
│  │  - 文件系统(SD/eMMC)        │      │  │  │  (帧分类/VL/CRC)      │  │   │
│  └────────────┬───────────────┘      │  │  └────────────────────────┘  │   │
│               │                      │  │  ┌────────────────────────┐  │   │
│  ┌────────────┴───────────────┐      │  │  │  冗余管理模块          │  │   │
│  │  PS外设                     │      │  │  │  (多通道冗余)          │  │   │
│  │  - GEM0 (通道0 MAC)        │      │  │  └────────────────────────┘  │   │
│  │  - GEM1 (EMIO→通道1)      │◄────►│  │  ┌────────────────────────┐  │   │
│  │  - UART (调试)             │ AXI  │  │  │  精确时间戳模块        │  │   │
│  │  - I2C (EEPROM配置)        │      │  │  │  (本地时钟/时间戳)     │  │   │
│  │  - SDIO (启动/存储)        │      │  │  └────────────────────────┘  │   │
│  └────────────────────────────┘      │  └──────────────┬───────────────┘   │
│                                      │                 │                   │
│  ┌────────────────────────────┐      │  ┌──────────────┴───────────────┐   │
│  │  PS DDR3 (1GB)             │      │  │  PHY接口模块                 │   │
│  │  - 帧缓冲区                │      │  │  - 通道0: PS GEM0→RTL8211E  │   │
│  │  - 调度表备份              │      │  │  - 通道1: PS GEM1→扩展PHY    │   │
│  │  - 诊断日志                │      │  │  - 通道2: PL MAC→扩展PHY(可选)│  │
│  └────────────────────────────┘      │  └──────────────────────────────┘   │
└──────────────────────────────────────┴──────────────────────────────────────┘
```

### 2.2 多通道以太网扩展方案

Mizar Z7板载仅1路千兆以太网，TTE需要多通道冗余。提供三种扩展方案：

#### 方案A：EMIO扩展（推荐）

利用PS GEM1通过EMIO路由到PL引脚，连接扩展板上的外部PHY芯片。

```
PS GEM1 ──EMIO──► PL IO ──RGMII──► 扩展板PHY(RTL8211F) ──► RJ45
                              │
                    使用JP1扩展口引出
                    需约18个PL IO (RGMII+MDIO/MDC)
```

**优势**：PS硬件MAC，性能可靠，Linux驱动现成
**劣势**：需设计扩展子卡，GEM1占用EMIO资源

#### 方案B：PL软核MAC扩展

在PL中实现Tri-Mode Ethernet MAC IP核，通过扩展口连接外部PHY。

```
PL TEMAC IP ──RGMII──► 扩展板PHY(RTL8211F) ──► RJ45
        │
    使用JP2扩展口引出
    需约18个PL IO + ~2000 LUTs (TEMAC)
```

**优势**：不依赖PS，纯PL实现，灵活度高
**劣势**：占用PL资源，需自研驱动

#### 方案C：单通道简化方案

仅使用板载1路以太网，实现0FT（无容错）TTE端系统。

```
PS GEM0 ──MIO──► RTL8211E ──► RJ45 (通道0)
```

**优势**：无需额外硬件，开发最快
**劣势**：无冗余，不符合1FT/2FT要求

#### 方案对比

| 对比项 | 方案A(EMIO) | 方案B(PL MAC) | 方案C(单通道) |
|--------|------------|---------------|--------------|
| 冗余能力 | 1FT(双通道) | 2FT(三通道) | 0FT |
| 额外硬件 | 1块PHY扩展卡 | 2块PHY扩展卡 | 无 |
| PL资源占用 | 低(~500 LUTs) | 中(~4000 LUTs) | 无 |
| 开发复杂度 | 中 | 高 | 低 |
| Linux驱动 | 原生支持 | 需自研 | 原生支持 |
| 推荐场景 | **原型验证** | 高可靠性需求 | 功能验证 |

**本方案默认采用方案A(EMIO)实现双通道1FT TTE端系统，同时保留方案B/C的切换能力。**

### 2.3 模块层次结构（Mizar Z7专用）

```
mizar_z7_tte_top
├── ps_system (Vivado Block Design)
│   ├── ps7 (Zynq PS7 IP)
│   │   ├── GEM0 → MIO[16:27] → RTL8211E (通道0)
│   │   ├── GEM1 → EMIO → PL (通道1)
│   │   ├── UART0 → MIO[14:15] → CH340
│   │   ├── I2C0 → MIO[50:51] → 24C32 EEPROM
│   │   ├── SDIO0 → MIO[40:45] → SD Card
│   │   ├── USB0 → MIO[28:39] → USB3320C
│   │   └── ENET0 MDIO → MIO[52:53] → RTL8211E
│   ├── axi_interconnect (PS-PL AXI总线)
│   ├── axi_bram_ctrl (调度表BRAM访问)
│   └── axi_dma (可选：高速数据搬移)
│
├── pl_tte_engine (TTE协议处理引擎)
│   ├── tte_clock_sync
│   │   ├── sync_master_fsm
│   │   ├── compression_master_fsm
│   │   ├── sync_client_fsm
│   │   ├── pcf_handler
│   │   ├── convergence_function
│   │   ├── transparent_clock
│   │   ├── clique_detection
│   │   └── local_clock_adjust
│   ├── tte_traffic_scheduler
│   │   ├── tt_scheduler
│   │   ├── rc_policer
│   │   ├── be_handler
│   │   ├── schedule_table (BRAM)
│   │   └── integration_cycle_counter
│   ├── tte_mac_sublayer
│   │   ├── frame_classifier
│   │   ├── vl_processor
│   │   ├── frame_assembler
│   │   ├── frame_parser
│   │   └── crc_engine
│   ├── tte_redundancy_mgr
│   │   ├── tt_redundancy
│   │   ├── rc_redundancy
│   │   └── channel_manager
│   ├── tte_host_interface
│   │   ├── axi_lite_regs
│   │   ├── tx_data_path
│   │   └── rx_data_path
│   ├── tte_diagnostics
│   │   ├── sync_diagnostics
│   │   ├── traffic_diagnostics
│   │   └── error_management
│   └── precise_timestamp
│       ├── local_clock_counter
│       ├── ts_capture_tx
│       └── ts_capture_rx
│
├── pl_phy_interface
│   ├── ch0_phy_if (PS GEM0, 由PS管理)
│   ├── ch1_rgmii_if (EMIO GEM1 RGMII接口)
│   │   ├── rgmii_tx (ODDR)
│   │   ├── rgmii_rx (IDDR)
│   │   └── mdio_if
│   └── ch2_rgmii_if (可选: PL MAC, JP2扩展)
│
├── pl_clocking
│   ├── mmcm_base (50MHz→125MHz/200MHz/25MHz)
│   └── pl_clock_domains
│
└── pl_util
    ├── led_status (同步状态LED)
    ├── key_control (功能控制按键)
    └── i2c_eeprom (配置参数存取)
```

---

## 3. PS-PL协同设计详细方案

### 3.1 功能划分原则

| 划分原则 | PS侧(ARM) | PL侧(FPGA) |
|----------|-----------|------------|
| 实时性 | 非实时/软实时 | 硬实时 |
| 确定性 | 不要求确定性 | 严格确定性 |
| 数据通路 | 控制面 | 数据面 |
| 时延要求 | 毫秒级 | 纳秒级 |

### 3.2 PS侧功能详细设计

#### 3.2.1 PS软件架构

```
┌──────────────────────────────────────────────┐
│              用户应用层                        │
│  ┌──────────┐ ┌──────────┐ ┌──────────────┐ │
│  │ TTE配置  │ │ 诊断监控 │ │ BE流量应用    │ │
│  │ 工具     │ │ 工具     │ │ (TCP/UDP)    │ │
│  └────┬─────┘ └────┬─────┘ └──────┬───────┘ │
│       │            │              │          │
│  ┌────┴────────────┴──────────────┴───────┐  │
│  │           TTE中间件 / API               │  │
│  │  - tte_send(vl_id, data, len)          │  │
│  │  - tte_recv(vl_id, buf, &len)          │  │
│  │  - tte_get_sync_status()               │  │
│  │  - tte_load_schedule(table)            │  │
│  │  - tte_get_diagnostics()               │  │
│  └────────────────┬───────────────────────┘  │
│                   │                          │
│  ┌────────────────┴───────────────────────┐  │
│  │           Linux内核                     │  │
│  │  ┌──────────────┐ ┌──────────────────┐ │  │
│  │  │ TTE设备驱动   │ │ 标准网络驱动      │ │  │
│  │  │ (chardev)    │ │ (GEM0/GEM1)     │ │  │
│  │  └──────┬───────┘ └────────┬─────────┘ │  │
│  │         │                   │           │  │
│  │  ┌──────┴───────────────────┴────────┐  │  │
│  │  │        AXI总线驱动                 │  │  │
│  │  └──────────────┬────────────────────┘  │  │
│  └─────────────────┼───────────────────────┘  │
│                    │                          │
│  ┌─────────────────┴───────────────────────┐  │
│  │  文件系统 (SD卡/eMMC)                    │  │
│  │  - /etc/tte/schedule.bin  调度表         │  │
│  │  - /etc/tte/vl_config.bin VL配置         │  │
│  │  - /var/log/tte_diag.log  诊断日志       │  │
│  └─────────────────────────────────────────┘  │
└──────────────────────────────────────────────┘
```

#### 3.2.2 PS设备驱动设计

TTE设备驱动作为字符设备(chardev)实现，通过AXI总线与PL侧交互：

```c
// TTE设备驱动核心接口
struct tte_device {
    void __iomem *regs;
    struct cdev cdev;
    struct class *class;
    dev_t dev_num;
    wait_queue_head_t rx_wait;
    spinlock_t tx_lock;
};

// 关键ioctl命令
#define TTE_IOC_LOAD_SCHEDULE   _IOW('T', 1, struct tte_schedule)
#define TTE_IOC_GET_SYNC_STATUS _IOR('T', 2, struct tte_sync_status)
#define TTE_IOC_SET_VL_CONFIG   _IOW('T', 3, struct tte_vl_config)
#define TTE_IOC_GET_DIAG        _IOR('T', 4, struct tte_diagnostics)
#define TTE_IOC_SEND_TT         _IOW('T', 5, struct tte_frame)
#define TTE_IOC_SEND_RC         _IOW('T', 6, struct tte_frame)
```

#### 3.2.3 PS侧配置管理

| 配置项 | 存储位置 | 加载方式 |
|--------|---------|---------|
| 调度表 | PS DDR3 / SD卡 | 启动时通过AXI写入PL BRAM |
| VL配置 | PS DDR3 / EEPROM | 启动时通过AXI写入PL寄存器 |
| 同步参数 | PS DDR3 / EEPROM | 启动时通过AXI写入PL寄存器 |
| MAC地址 | I2C EEPROM | 启动时读取 |
| PHY配置 | 运行时MDIO | PS GEM驱动自动配置 |

### 3.3 PL侧功能详细设计

#### 3.3.1 AXI寄存器映射

PS通过AXI-Lite总线访问PL侧寄存器，寄存器地址空间定义如下：

| 偏移地址 | 名称 | 读/写 | 描述 |
|----------|------|-------|------|
| 0x0000 | TTE_CTRL | R/W | 全局控制寄存器 |
| 0x0004 | TTE_STATUS | R | 全局状态寄存器 |
| 0x0008 | SYNC_CTRL | R/W | 同步控制寄存器 |
| 0x000C | SYNC_STATUS | R | 同步状态寄存器 |
| 0x0010 | SYNC_ROLE | R/W | 同步角色配置(SM/CM/SC) |
| 0x0014 | SYNC_DOMAIN | R/W | 同步域配置 |
| 0x0018 | SYNC_PRIORITY | R/W | 同步优先级 |
| 0x001C | INTEGRATION_CYCLE | R | 当前集成周期号 |
| 0x0020 | LOCAL_CLOCK_HI | R | 本地时钟高32位 |
| 0x0024 | LOCAL_CLOCK_LO | R | 本地时钟低32位 |
| 0x0028 | CLOCK_CORRECTION | R | 时钟校正值 |
| 0x002C | PRECISION_WINDOW | R/W | 精度窗口配置 |
| 0x0030 | MAX_TRANS_CLK | R/W | 最大透明时钟值 |
| 0x0040 | SCHED_CTRL | R/W | 调度器控制寄存器 |
| 0x0044 | SCHED_STATUS | R | 调度器状态寄存器 |
| 0x0048 | SCHED_TABLE_BASE | R/W | 调度表BRAM基地址 |
| 0x004C | SCHED_TABLE_SIZE | R/W | 调度表条目数 |
| 0x0050 | CLUSTER_CYCLE_LEN | R/W | 集群周期长度 |
| 0x0060 | REDUND_CTRL | R/W | 冗余控制寄存器 |
| 0x0064 | REDUND_STATUS | R | 冗余状态寄存器 |
| 0x0068 | CHANNEL_MASK | R/W | 通道使能掩码 |
| 0x0080 | DIAG_SYNC_ERR | R | 同步错误计数 |
| 0x0084 | DIAG_TT_ERR | R | TT帧错误计数 |
| 0x0088 | DIAG_RC_ERR | R | RC帧错误计数 |
| 0x008C | DIAG_CLIQUE | R | 团检测事件计数 |
| 0x0100-0x01FF | VL_CFG[0..31] | R/W | VL配置寄存器组 |
| 0x0200-0x02FF | TX_FIFO_DATA | R/W | 发送FIFO数据端口 |
| 0x0300-0x03FF | RX_FIFO_DATA | R | 接收FIFO数据端口 |

#### 3.3.2 PS-PL数据通路

```
发送路径:
┌──────────┐    ┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│ PS应用    │───►│ AXI DMA /    │───►│ TX FIFO      │───►│ TTE调度器    │
│ (用户数据)│    │ AXI-Lite写   │    │ (BRAM/DDR)   │    │ (TT/RC/BE)   │
└──────────┘    └──────────────┘    └──────────────┘    └──────┬───────┘
                                                               │
                                                    ┌──────────┴──────────┐
                                                    │  帧组装 + CRC +     │
                                                    │  冗余复制            │
                                                    └──────────┬──────────┘
                                                               │
                                              ┌────────────────┼────────────────┐
                                              ▼                ▼                ▼
                                        ┌──────────┐    ┌──────────┐    ┌──────────┐
                                        │ 通道0    │    │ 通道1    │    │ 通道2    │
                                        │ PS GEM0  │    │ PS GEM1  │    │ PL MAC   │
                                        │ (MIO)    │    │ (EMIO)   │    │ (可选)   │
                                        └──────────┘    └──────────┘    └──────────┘

接收路径:
┌──────────┐    ┌──────────┐    ┌──────────┐         ┌──────────────┐    ┌──────────┐
│ 通道0    │    │ 通道1    │    │ 通道2    │         │ TTE帧分类    │    │ PS应用    │
│ PS GEM0  │    │ PS GEM1  │    │ PL MAC   │         │ + 冗余合并   │    │ (用户数据)│
└────┬─────┘    └────┬─────┘    └────┬─────┘         └──────┬───────┘    └────▲─────┘
     │               │               │                      │                 │
     └───────────────┴───────────────┘                      │                 │
                           │                               ▼                 │
                           └──────────────────────► PL帧解析+VL处理 ────────►│
                                                          │                 │
                                                    ┌─────┴─────┐    ┌─────┴──────┐
                                                    │ RX FIFO   │───►│ AXI DMA /  │
                                                    │ (BRAM)    │    │ AXI-Lite读 │
                                                    └───────────┘    └────────────┘
```

---

## 4. 时钟与同步系统设计

### 4.1 PL时钟方案

Mizar Z7 PL侧仅有50MHz有源晶振，需通过MMCM生成TTE所需的各种时钟：

```
PL_CLK_50M (H16, 50MHz)
        │
        ▼
┌───────────────────┐
│   MMCM_BASE        │
│   CLKIN1: 50MHz    │
│                     │
│   CLKOUT0: 200MHz  │────► 本地时钟计数器 (200MHz, 5ns分辨率)
│   CLKOUT1: 125MHz  │────► RGMII接口时钟 / 以太网MAC时钟
│   CLKOUT2: 50MHz   │────► PL逻辑主时钟 (保持与输入同频)
│   CLKOUT3: 25MHz   │────► 100M以太网参考时钟
│   CLKOUT4: 10MHz   │────► 可选：外部同步参考
│   LOCKED ──────────► 全局复位控制
└───────────────────┘
```

**MMCM配置参数**：

| 参数 | 值 | 说明 |
|------|-----|------|
| CLKIN1 | 50MHz | 输入频率 |
| VCO_FREQ | 1000MHz | VCO频率 = 50 × 20 |
| CLKOUT0 | 200MHz (VCO/5) | 时间戳时钟 |
| CLKOUT1 | 125MHz (VCO/8) | 以太网时钟 |
| CLKOUT2 | 50MHz (VCO/20) | 逻辑主时钟 |
| CLKOUT3 | 25MHz (VCO/40) | 百兆参考 |
| CLKFBOUT_MULT_F | 20.000 | 反馈分频 |
| CLKOUT0_DIVIDE_F | 5.000 | 200MHz分频 |
| CLKOUT1_DIVIDE | 8 | 125MHz分频 |

### 4.2 精确时间戳模块

```verilog
module precise_timestamp #(
    parameter CLK_FREQ = 200000000
) (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire        ts_capture_tx,
    input  wire        ts_capture_rx,

    input  wire [63:0] clock_correction,

    output reg  [63:0] local_clock,
    output reg  [63:0] tx_timestamp,
    output reg  [63:0] rx_timestamp
);

    localparam NS_PER_TICK = 5;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            local_clock <= 64'd0;
        end else begin
            local_clock <= local_clock + NS_PER_TICK;
        end
    end

    always @(posedge clk_200m) begin
        if (ts_capture_tx) tx_timestamp <= local_clock;
        if (ts_capture_rx) rx_timestamp <= local_clock;
    end

endmodule
```

**时间戳捕获点选择**：

| 方向 | 捕获点 | 实现方式 |
|------|--------|----------|
| TX | 帧前导码第一个字节发送时刻 | PS GEM0/GEM1内部时间戳(需配置) 或 PL侧RGMII TX_CTL上升沿 |
| RX | SFD最后一位到达时刻 | PL侧RGMII RX_CTL检测 或 PS GEM内部时间戳 |

**对于PS GEM通道**：Zynq PS GEM支持IEEE 1588时间戳，可配置PTP寄存器捕获时间戳。PL侧通过AXI读取PS GEM的时间戳寄存器。

**对于EMIO通道**：在PL侧直接检测RGMII信号边沿捕获时间戳，精度更高。

### 4.3 时钟同步模块适配

#### 4.3.1 同步角色配置

Mizar Z7端系统可配置为SM、CM或SC角色，通过PS侧AXI寄存器动态配置：

```verilog
module sync_role_config (
    input  wire [1:0]  sync_role,
    output wire        enable_sm,
    output wire        enable_cm,
    output wire        enable_sc
);

    assign enable_sm = (sync_role == 2'b01);
    assign enable_cm = (sync_role == 2'b10);
    assign enable_sc = (sync_role == 2'b11);

endmodule
```

#### 4.3.2 压缩函数实现

基于Mizar Z7的PL资源，压缩函数采用排序网络+选择逻辑实现：

```verilog
module convergence_function #(
    parameter MAX_SM = 8,
    parameter CLK_WIDTH = 64
) (
    input  wire                        clk_200m,
    input  wire                        rst_n,
    input  wire [CLK_WIDTH-1:0]        sm_clock_values [0:MAX_SM-1],
    input  wire [4:0]                  num_valid_sm,
    input  wire [4:0]                  num_faulty_sm,
    output reg  [CLK_WIDTH-1:0]        compressed_clock,
    output reg                         valid
);

    wire [CLK_WIDTH-1:0] sorted_values [0:MAX_SM-1];

    odd_even_merge_sort #(
        .N(MAX_SM),
        .W(CLK_WIDTH)
    ) u_sort (
        .clk(clk_200m),
        .rst_n(rst_n),
        .din(sm_clock_values),
        .dout(sorted_values)
    );

    always @(*) begin
        valid = 1'b1;
        case (num_valid_sm)
            5'd1: compressed_clock = sorted_values[0];
            5'd2: compressed_clock = (sorted_values[0] + sorted_values[1]) >> 1;
            5'd3: compressed_clock = sorted_values[1];
            5'd4: compressed_clock = (sorted_values[1] + sorted_values[2]) >> 1;
            5'd5: compressed_clock = sorted_values[2];
            5'd6: compressed_clock = (sorted_values[2] + sorted_values[3]) >> 1;
            5'd7: compressed_clock = sorted_values[3];
            default: begin
                if (num_valid_sm > 2 * num_faulty_sm) begin
                    compressed_clock = (sorted_values[num_faulty_sm]
                                      + sorted_values[num_valid_sm - 1 - num_faulty_sm]) >> 1;
                end else begin
                    compressed_clock = {CLK_WIDTH{1'b0}};
                    valid = 1'b0;
                end
            end
        endcase
    end

endmodule
```

#### 4.3.3 本地时钟校正

```verilog
module local_clock_adjust #(
    parameter CLK_WIDTH = 64,
    parameter MAX_CORRECTION = 32'd1000
) (
    input  wire                clk_200m,
    input  wire                rst_n,
    input  wire [CLK_WIDTH-1:0] local_clock,
    input  wire [CLK_WIDTH-1:0] compressed_clock,
    input  wire                correction_enable,
    input  wire [31:0]         precision_window,
    output reg  [CLK_WIDTH-1:0] correction_value,
    output reg                 correction_valid
);

    wire signed [CLK_WIDTH-1:0] diff;
    assign diff = $signed(compressed_clock) - $signed(local_clock);

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            correction_value <= {CLK_WIDTH{1'b0}};
            correction_valid <= 1'b0;
        end else if (correction_enable) begin
            if (diff > 0 && diff < precision_window) begin
                correction_value <= diff;
                correction_valid <= 1'b1;
            end else if (diff < 0 && (-diff) < precision_window) begin
                correction_value <= diff;
                correction_valid <= 1'b1;
            end else begin
                correction_valid <= 1'b0;
            end
        end
    end

endmodule
```

### 4.4 透明时钟实现

```verilog
module transparent_clock #(
    parameter TC_WIDTH = 32
) (
    input  wire                clk_200m,
    input  wire                rst_n,
    input  wire [TC_WIDTH-1:0] max_transparent_clock,
    input  wire [TC_WIDTH-1:0] transparent_clock_rx,
    input  wire [63:0]         rx_timestamp,
    output reg  [63:0]         permanence_point,
    output reg  [TC_WIDTH-1:0] updated_transparent_clock
);

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            permanence_point <= 64'd0;
            updated_transparent_clock <= {TC_WIDTH{1'b0}};
        end else begin
            permanence_point <= rx_timestamp
                             + (max_transparent_clock - transparent_clock_rx);
            updated_transparent_clock <= transparent_clock_rx;
        end
    end

endmodule
```

---

## 5. 以太网接口详细设计

### 5.1 通道0：PS GEM0 (板载RTL8211E)

板载千兆以太网通过PS GEM0连接RTL8211E PHY，使用RGMII接口。

**PS GEM0 MIO引脚分配**：

| 信号 | MIO引脚 | 功能 |
|------|---------|------|
| TX_CLK | MIO16 | RGMII发送时钟 |
| TXD0 | MIO17 | 发送数据0 |
| TXD1 | MIO18 | 发送数据1 |
| TXD2 | MIO19 | 发送数据2 |
| TXD3 | MIO20 | 发送数据3 |
| TX_CTL | MIO21 | 发送控制 |
| RX_CLK | MIO22 | RGMII接收时钟 |
| RXD0 | MIO23 | 接收数据0 |
| RXD1 | MIO24 | 接收数据1 |
| RXD2 | MIO25 | 接收数据2 |
| RXD3 | MIO26 | 接收数据3 |
| RX_CTL | MIO27 | 接收控制 |
| MDC | MIO52 | 管理数据时钟 |
| MDIO | MIO53 | 管理数据输入输出 |

**TTE帧收发路径**：

```
发送: PS应用 → TTE驱动 → AXI → PL帧组装+调度 → PS GEM0 → RTL8211E
接收: RTL8211E → PS GEM0 → PL帧分类+冗余合并 → AXI → TTE驱动 → PS应用
```

**关键问题**：PS GEM0由PS以太网驱动控制，TTE帧需要绕过Linux TCP/IP栈直接处理。

**解决方案**：在PS GEM0驱动中增加TTE帧过滤钩子，或使用raw socket直接收发TTE帧。对于TT/PCF帧的精确调度发送，需要PL侧配合控制发送时机。

### 5.2 通道1：PS GEM1 EMIO扩展

通过EMIO将PS GEM1的RGMII信号路由到PL引脚，连接扩展板上的PHY芯片。

**EMIO引脚分配（使用JP1扩展口）**：

| 信号 | JP1引脚 | PL引脚 | 方向 |
|------|---------|--------|------|
| RGMII_TX_CLK | JP1-1/2 | N18/P18 | O (差分) |
| RGMII_TXD0 | JP1-3/4 | R16/R17 | O (差分) |
| RGMII_TXD1 | JP1-5/6 | T17/R18 | O (差分) |
| RGMII_TXD2 | JP1-7/8 | T16/U17 | O (差分) |
| RGMII_TXD3 | JP1-9/10 | W18/W19 | O (差分) |
| RGMII_TX_CTL | JP1-13/14 | Y18/Y19 | O (差分) |
| RGMII_RX_CLK | JP1-15/16 | Y16/Y17 | I (差分) |
| RGMII_RXD0 | JP1-17/18 | V17/V18 | I (差分) |
| RGMII_RXD1 | JP1-19/20 | V16/W16 | I (差分) |
| RGMII_RXD2 | JP1-21/22 | V15/W15 | I (差分) |
| RGMII_RXD3 | JP1-23/24 | U14/U15 | I (差分) |
| RGMII_RX_CTL | JP1-25/26 | U13/V13 | I (差分) |
| MDC | JP1-27 | T12 | O |
| MDIO | JP1-28 | U12 | IO |
| PHY_RST_N | JP1-37 | T11 | O |

**RGMII接口PL侧实现**：

```verilog
module rgmii_emio_if (
    input  wire        clk_125m,
    input  wire        clk_200m,
    input  wire        rst_n,

    output wire        rgmii_tx_clk_p,
    output wire        rgmii_tx_clk_n,
    output wire [3:0]  rgmii_txd_p,
    output wire [3:0]  rgmii_txd_n,
    output wire        rgmii_tx_ctl_p,
    output wire        rgmii_tx_ctl_n,

    input  wire        rgmii_rx_clk_p,
    input  wire        rgmii_rx_clk_n,
    input  wire [3:0]  rgmii_rxd_p,
    input  wire [3:0]  rgmii_rxd_n,
    input  wire        rgmii_rx_ctl_p,
    input  wire        rgmii_rx_ctl_n,

    output wire        phy_mdc,
    inout  wire        phy_mdio,
    output wire        phy_rst_n,

    input  wire [7:0]  tx_data,
    input  wire        tx_valid,
    input  wire        tx_last,
    output wire        tx_ready,

    output wire [7:0]  rx_data,
    output wire        rx_valid,
    output wire        rx_last,
    output wire        rx_error
);

    ODDR #(
        .DDR_CLK_EDGE("SAME_EDGE")
    ) u_tx_clk_oddr (
        .C(clk_125m),
        .CE(1'b1),
        .D1(1'b1),
        .D2(1'b0),
        .Q(rgmii_tx_clk_p)
    );

    genvar i;
    generate
        for (i = 0; i < 4; i = i + 1) begin : gen_tx_data_oddr
            ODDR #(
                .DDR_CLK_EDGE("SAME_EDGE")
            ) u_txd_oddr (
                .C(clk_125m),
                .CE(1'b1),
                .D1(tx_data[i]),
                .D2(tx_data[i+4]),
                .Q(rgmii_txd_p[i])
            );
        end
    endgenerate

    IDDR #(
        .DDR_CLK_EDGE("SAME_EDGE_PIPELINED")
    ) u_rx_clk_iddr (
        .C(clk_125m),
        .CE(1'b1),
        .D(rgmii_rx_clk_p),
        .Q1(),
        .Q2()
    );

endmodule
```

### 5.3 扩展板设计要求

通道1需要外接PHY扩展子卡，设计要求如下：

```
┌─────────────────────────────────────────────┐
│          PHY扩展子卡                          │
│                                              │
│  ┌──────────┐    ┌──────────┐    ┌────────┐ │
│  │ JP1连接器 │───►│RTL8211F  │───►│ RJ45   │ │
│  │ (RGMII)  │    │ PHY      │    │ 带变压器│ │
│  └──────────┘    └──────────┘    └────────┘ │
│                                              │
│  电源: 3.3V (从JP1 VCC_3V3取)                │
│        1.8V (板载LDO给RGMII IO供电)           │
│                                              │
│  RGMII信号:                                   │
│  - TX_CLK/TXD[3:0]/TX_CTL (MAC→PHY)        │
│  - RX_CLK/RXD[3:0]/RX_CTL (PHY→MAC)        │
│  - MDC/MDIO (管理接口)                       │
│  - PHY_RST_N (复位)                          │
│                                              │
│  注意事项:                                    │
│  - RGMII信号需1.8V电平转换                    │
│  - TX侧需加2ns延迟或PHY内部延迟配置           │
│  - RX侧PHY需配置2ns延迟                      │
│  - 走线等长控制在300mil以内                    │
└─────────────────────────────────────────────┘
```

---

## 6. 流量调度模块适配设计

### 6.1 调度表存储策略

Mizar Z7的PL BRAM有限(4.9Mb)，调度表存储采用分层策略：

| 层级 | 存储介质 | 内容 | 访问方式 |
|------|---------|------|---------|
| L1 | PL BRAM (双端口) | 当前集成周期的调度条目 | PL实时访问，零延迟 |
| L2 | PS DDR3 | 完整调度表(所有周期) | PS预取下一周期条目到L1 |
| L3 | SD卡/eMMC | 调度表持久化存储 | 启动时加载到DDR3 |

**L1 BRAM调度表设计**：

```
BRAM容量分配:
- 调度表: 8个BRAM18K = 144Kbit = 18KB
  - 最多256个调度条目 × 64bit = 2KB (当前周期)
  - 预取缓冲: 4个周期的条目 = 8KB
  - 索引表: 2KB
- TX/RX FIFO: 4个BRAM18K = 8KB (各4KB)
- PCF缓冲: 2个BRAM18K = 4KB
- 其他: 2个BRAM18K = 4KB
- 合计: 16个BRAM18K (剩余124个供其他模块使用)
```

### 6.2 TT调度器实现

```verilog
module tt_scheduler #(
    parameter MAX_ENTRIES = 256,
    parameter ENTRY_WIDTH = 64
) (
    input  wire                clk_200m,
    input  wire                rst_n,
    input  wire                clk_50m,

    input  wire [15:0]         current_integration_cycle,
    input  wire [63:0]         local_clock,

    input  wire [ENTRY_WIDTH-1:0] sched_entry_rd_data,
    output reg  [15:0]         sched_entry_addr,

    output reg  [15:0]         trigger_vl_id,
    output reg                 trigger_valid,
    output reg  [3:0]          trigger_channel_mask,

    input  wire                tx_complete
);

    reg [15:0] entry_idx;
    reg [15:0] entry_count;
    reg        scanning;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            entry_idx <= 16'd0;
            scanning <= 1'b0;
            trigger_valid <= 1'b0;
        end else begin
            trigger_valid <= 1'b0;

            if (!scanning) begin
                entry_idx <= 16'd0;
                scanning <= 1'b1;
            end else if (entry_idx < entry_count) begin
                sched_entry_addr <= entry_idx;

                if (sched_entry_rd_data[63:48] == current_integration_cycle &&
                    sched_entry_rd_data[47:16] <= local_clock[31:0] &&
                    !trigger_valid) begin
                    trigger_vl_id <= sched_entry_rd_data[47:32];
                    trigger_channel_mask <= sched_entry_rd_data[15:12];
                    trigger_valid <= 1'b1;
                    entry_idx <= entry_idx + 16'd1;
                end else begin
                    entry_idx <= entry_idx + 16'd1;
                end
            end else begin
                scanning <= 1'b0;
            end
        end
    end

endmodule
```

### 6.3 RC令牌桶监管器

```verilog
module rc_policer #(
    parameter CLK_FREQ = 200000000
) (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire [15:0] vl_id,
    input  wire [15:0] frame_length,
    input  wire        frame_valid,

    input  wire [31:0] bag_ns,
    input  wire [31:0] max_jitter_ns,
    input  wire [15:0] max_frame_size,

    output reg         frame_pass,
    output reg         frame_drop
);

    reg [63:0] last_tx_time [0:31];
    reg [63:0] local_time;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            frame_pass <= 1'b0;
            frame_drop <= 1'b0;
        end else if (frame_valid) begin
            if (frame_length > max_frame_size) begin
                frame_pass <= 1'b0;
                frame_drop <= 1'b1;
            end else if ((local_time - last_tx_time[vl_id[4:0]]) >= bag_ns) begin
                frame_pass <= 1'b1;
                frame_drop <= 1'b0;
                last_tx_time[vl_id[4:0]] <= local_time;
            end else begin
                frame_pass <= 1'b0;
                frame_drop <= 1'b1;
            end
        end
    end

endmodule
```

---

## 7. 冗余管理模块设计

### 7.1 双通道冗余架构

Mizar Z7采用方案A(EMIO)实现双通道1FT冗余：

```
┌──────────────────────────────────────────────────────┐
│                 双通道冗余管理器                       │
│                                                      │
│  发送方向:                                            │
│  ┌──────────┐     ┌──────────────┐                   │
│  │ TTE帧    │────►│ 帧复制器      │                   │
│  │ (待发送) │     │ (TT:双发,RC:  │                   │
│  └──────────┘     │  双发,BE:单发)│                   │
│                   └──────┬───────┘                   │
│                          │                            │
│               ┌──────────┼──────────┐                │
│               ▼                     ▼                │
│        ┌────────────┐        ┌────────────┐          │
│        │ 通道0      │        │ 通道1      │          │
│        │ PS GEM0    │        │ PS GEM1    │          │
│        │ (MIO)      │        │ (EMIO)     │          │
│        └────────────┘        └────────────┘          │
│                                                      │
│  接收方向:                                            │
│        ┌────────────┐        ┌────────────┐          │
│        │ 通道0      │        │ 通道1      │          │
│        │ PS GEM0    │        │ PS GEM1    │          │
│        └─────┬──────┘        └─────┬──────┘          │
│              │                     │                  │
│              ▼                     ▼                  │
│        ┌──────────────────────────────────┐          │
│        │     帧合并器 (首有效策略)          │          │
│        │  TT: 接收窗口+VL-ID匹配          │          │
│        │  RC: 序列号去重                   │          │
│        │  BE: 无冗余                       │          │
│        └──────────────┬───────────────────┘          │
│                       ▼                              │
│               ┌──────────────┐                       │
│               │ 上层处理      │                       │
│               └──────────────┘                       │
└──────────────────────────────────────────────────────┘
```

### 7.2 TT帧冗余处理

```verilog
module tt_redundancy_merge (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire [15:0] ch0_vl_id,
    input  wire [63:0] ch0_rx_timestamp,
    input  wire        ch0_frame_valid,
    input  wire [7:0]  ch0_frame_data,
    input  wire        ch0_frame_last,

    input  wire [15:0] ch1_vl_id,
    input  wire [63:0] ch1_rx_timestamp,
    input  wire        ch1_frame_valid,
    input  wire [7:0]  ch1_frame_data,
    input  wire        ch1_frame_last,

    output reg  [15:0] merged_vl_id,
    output reg  [63:0] merged_timestamp,
    output reg         merged_frame_valid,
    output reg  [7:0]  merged_frame_data,
    output reg         merged_frame_last,
    output reg         merged_channel
);

    reg [15:0] accepted_vl_id;
    reg [63:0] accepted_time;
    reg        vl_accepted;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            vl_accepted <= 1'b0;
            merged_frame_valid <= 1'b0;
        end else begin
            merged_frame_valid <= 1'b0;

            if (ch0_frame_valid && !vl_accepted) begin
                merged_frame_data <= ch0_frame_data;
                merged_frame_last <= ch0_frame_last;
                merged_frame_valid <= 1'b1;
                merged_channel <= 1'd0;
                if (ch0_frame_last) begin
                    vl_accepted <= 1'b0;
                end else begin
                    vl_accepted <= 1'b1;
                    accepted_vl_id <= ch0_vl_id;
                    accepted_time <= ch0_rx_timestamp;
                end
            end else if (ch1_frame_valid && !vl_accepted) begin
                merged_frame_data <= ch1_frame_data;
                merged_frame_last <= ch1_frame_last;
                merged_frame_valid <= 1'b1;
                merged_channel <= 1'd1;
                if (ch1_frame_last) begin
                    vl_accepted <= 1'b0;
                end else begin
                    vl_accepted <= 1'b1;
                    accepted_vl_id <= ch1_vl_id;
                    accepted_time <= ch1_rx_timestamp;
                end
            end else if (ch0_frame_valid && vl_accepted && ch0_vl_id == accepted_vl_id) begin
                merged_frame_data <= ch0_frame_data;
                merged_frame_last <= ch0_frame_last;
                merged_frame_valid <= 1'b1;
                merged_channel <= 1'd0;
                if (ch0_frame_last) vl_accepted <= 1'b0;
            end else if (ch1_frame_valid && vl_accepted && ch1_vl_id == accepted_vl_id) begin
                merged_frame_data <= ch1_frame_data;
                merged_frame_last <= ch1_frame_last;
                merged_frame_valid <= 1'b1;
                merged_channel <= 1'd1;
                if (ch1_frame_last) vl_accepted <= 1'b0;
            end

            if (ch0_frame_last || ch1_frame_last) begin
                vl_accepted <= 1'b0;
            end
        end
    end

endmodule
```

---

## 8. Vivado工程配置

### 8.1 Block Design搭建

```
Vivado Block Design:
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│  ┌───────────────────────────────────────────────────────┐  │
│  │ ZYNQ7 PS                                              │  │
│  │ ┌─────────────┐ ┌─────────────┐ ┌──────────────────┐ │  │
│  │ │ GEM0        │ │ GEM1        │ │ UART0            │ │  │
│  │ │ MIO[16:27]  │ │ EMIO        │ │ MIO[14:15]       │ │  │
│  │ │ → RTL8211E  │ │ → PL IO     │ │ → CH340          │ │  │
│  │ └─────────────┘ └─────────────┘ └──────────────────┘ │  │
│  │ ┌─────────────┐ ┌─────────────┐ ┌──────────────────┐ │  │
│  │ │ I2C0        │ │ SDIO0       │ │ USB0             │ │  │
│  │ │ MIO[50:51]  │ │ MIO[40:45]  │ │ MIO[28:39]       │ │  │
│  │ │ → 24C32     │ │ → SD Card   │ │ → USB3320C       │ │  │
│  │ └─────────────┘ └─────────────┘ └──────────────────┘ │  │
│  │                                                       │  │
│  │ M_AXI_GP0 ──────────────────────────────────────────►│  │
│  │ (32-bit, 0x4000_0000 - 0x7FFF_FFFF)                  │  │
│  └───────────────────────────────────────────────────────┘  │
│                          │                                  │
│                          ▼                                  │
│  ┌───────────────────────────────────────────────────────┐  │
│  │ AXI Interconnect                                      │  │
│  │ M00 ──► AXI-Lite 寄存器 (TTE控制/状态)                │  │
│  │ M01 ──► AXI BRAM Ctrl (调度表BRAM)                    │  │
│  │ M02 ──► AXI DMA (可选，高速数据搬移)                   │  │
│  └───────────────────────────────────────────────────────┘  │
│                                                             │
│  ┌───────────────────────────────────────────────────────┐  │
│  │ PL TTE Engine (RTL模块)                               │  │
│  │ - AXI-Lite寄存器接口                                   │  │
│  │ - 调度表BRAM (双端口: AXI读 + PL实时读)                │  │
│  │ - GEM1 EMIO RGMII接口                                  │  │
│  │ - LED/KEY接口                                          │  │
│  │ - MMCM时钟生成                                          │  │
│  └───────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

### 8.2 PS7配置参数

| 配置项 | 设置值 | 说明 |
|--------|--------|------|
| PLL FCLK_CLK0 | 100MHz | PS-PL AXI时钟 |
| PLL FCLK_CLK1 | 200MHz | PL逻辑时钟(可选) |
| M_AXI_GP0 | 使能, 32-bit | PS→PL AXI主接口 |
| GEM0 | MIO, RGMII, 1000Mbps | 通道0以太网 |
| GEM1 | EMIO, RGMII, 1000Mbps | 通道1以太网(扩展) |
| GEM0 MDIO | MIO[52:53] | 通道0 PHY管理 |
| GEM1 MDIO | EMIO | 通道1 PHY管理 |
| UART0 | MIO[14:15] | 调试串口 |
| I2C0 | MIO[50:51] | EEPROM |
| SDIO0 | MIO[40:45] | SD卡 |
| USB0 | MIO[28:39] | USB Host |
| Bank 34 VCCIO | 3.3V (默认) | JP1扩展口IO电平 |
| Bank 35 VCCIO | 3.3V (默认) | JP2扩展口IO电平 |

### 8.3 约束文件(XDC)关键约束

```tcl
# PL时钟约束
set_property PACKAGE_PIN H16 [get_ports PL_CLK_50M]
set_property IOSTANDARD LVCMOS33 [get_ports PL_CLK_50M]
create_clock -period 20.000 -name pl_clk_50m [get_ports PL_CLK_50M]

# MMCM生成时钟约束
create_generated_clock -name clk_200m -master_clock pl_clk_50m \
    -divide_by 5 [get_pins mmcm_base_inst/CLKOUT0]
create_generated_clock -name clk_125m -master_clock pl_clk_50m \
    -divide_by 8 [get_pins mmcm_base_inst/CLKOUT1]

# LED状态指示
set_property PACKAGE_PIN G14 [get_ports led_sync_status]
set_property IOSTANDARD LVCMOS33 [get_ports led_sync_status]
set_property PACKAGE_PIN C20 [get_ports led_ch0_link]
set_property IOSTANDARD LVCMOS33 [get_ports led_ch0_link]
set_property PACKAGE_PIN B20 [get_ports led_ch1_link]
set_property IOSTANDARD LVCMOS33 [get_ports led_ch1_link]
set_property PACKAGE_PIN H17 [get_ports led_error]
set_property IOSTANDARD LVCMOS33 [get_ports led_error]

# 按键输入
set_property PACKAGE_PIN R19 [get_ports key_sync_role]
set_property IOSTANDARD LVCMOS33 [get_ports key_sync_role]
set_property PACKAGE_PIN T19 [get_ports key_reset_sync]
set_property IOSTANDARD LVCMOS33 [get_ports key_reset_sync]

# 通道1 EMIO RGMII引脚约束 (JP1扩展口)
set_property PACKAGE_PIN N18 [get_ports ch1_rgmii_tx_clk]
set_property IOSTANDARD LVCMOS33 [get_ports ch1_rgmii_tx_clk]
set_property PACKAGE_PIN R16 [get_ports {ch1_rgmii_txd[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {ch1_rgmii_txd[0]}]

# RGMII时序约束
set_output_delay -clock [get_clocks clk_125m] -max 2.0 \
    [get_ports {ch1_rgmii_txd[*]}]
set_output_delay -clock [get_clocks clk_125m] -min -0.5 \
    [get_ports {ch1_rgmii_txd[*]}]
set_input_delay -clock [get_clocks clk_125m_rx] -max 2.2 \
    [get_ports {ch1_rgmii_rxd[*]}]
set_input_delay -clock [get_clocks clk_125m_rx] -min -0.5 \
    [get_ports {ch1_rgmii_rxd[*]}]
```

---

## 9. FPGA资源预算（Mizar Z7专用）

### 9.1 PL资源详细估算

| 模块 | LUT | FF | BRAM(18K) | DSP | 说明 |
|------|-----|----|-----------|-----|------|
| 时钟同步(SM) | 2,200 | 1,600 | 2 | 0 | SM状态机+PCF处理 |
| 时钟同步(CM) | 2,800 | 2,100 | 3 | 0 | CM状态机+压缩函数 |
| 时钟同步(SC) | 1,500 | 1,100 | 1 | 0 | SC状态机(简化) |
| 精确时间戳 | 800 | 600 | 0 | 0 | 64-bit计数器+捕获 |
| 透明时钟 | 400 | 300 | 0 | 0 | 延迟计算 |
| 团检测 | 600 | 400 | 1 | 0 | 成员向量比较 |
| TT调度器 | 1,500 | 1,000 | 8 | 0 | 调度表+触发逻辑 |
| RC监管器 | 800 | 600 | 2 | 0 | 令牌桶×32VL |
| BE处理 | 300 | 200 | 1 | 0 | 简单FIFO |
| MAC帧分类 | 1,200 | 800 | 0 | 0 | CT-Marker检测 |
| VL处理 | 600 | 400 | 1 | 0 | VL路由 |
| 帧组装/解析 | 1,000 | 700 | 0 | 0 | MAC头部+CRC |
| CRC引擎 | 300 | 200 | 0 | 0 | CRC-32生成/校验 |
| 冗余管理(双通道) | 700 | 500 | 1 | 0 | 帧复制+合并 |
| AXI-Lite寄存器 | 1,000 | 800 | 2 | 0 | 寄存器文件 |
| TX/RX FIFO | 200 | 150 | 4 | 0 | 数据缓冲 |
| EMIO RGMII接口 | 1,200 | 900 | 0 | 0 | ODDR/IDDR+MDIO |
| MMCM+复位 | 100 | 80 | 0 | 0 | 时钟生成 |
| LED/KEY/诊断 | 400 | 300 | 1 | 0 | 状态指示+诊断 |
| **合计(SM角色)** | **~14,900** | **~10,930** | **~27** | **0** | |
| **合计(CM角色)** | **~15,500** | **~11,430** | **~28** | **0** | |
| **合计(SC角色)** | **~13,600** | **~9,930** | **~24** | **0** | |
| **XC7Z020总量** | **53,200** | **106,400** | **140** | **220** | |
| **利用率(SM)** | **28.0%** | **10.3%** | **19.3%** | **0%** | |

### 9.2 资源裕量分析

| 资源 | 已用 | 总量 | 利用率 | 裕量 | 评估 |
|------|------|------|--------|------|------|
| LUT | ~14,900 | 53,200 | 28% | 38,300 | 充裕，可扩展功能 |
| FF | ~10,930 | 106,400 | 10% | 95,470 | 非常充裕 |
| BRAM18K | ~27 | 140 | 19% | 113 | 充裕，可增加缓冲深度 |
| DSP | 0 | 220 | 0% | 220 | 可用于时钟滤波 |

**结论**：XC7Z020的PL资源完全满足双通道1FT TTE端系统需求，资源利用率在30%以内，有充足裕量用于功能扩展和时序优化。

---

## 10. PS侧软件设计

### 10.1 软件架构层次

```
┌─────────────────────────────────────────────────────┐
│                   用户空间                            │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐ │
│  │ tte_config  │  │ tte_monitor │  │ tte_app      │ │
│  │ (配置工具)  │  │ (监控工具)  │  │ (用户应用)   │ │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘ │
│         │                │                │         │
│  ┌──────┴────────────────┴────────────────┴──────┐ │
│  │              libtte (TTE用户态库)               │ │
│  │  - tte_init()                                  │ │
│  │  - tte_send_tt(vl_id, data, len)               │ │
│  │  - tte_recv_tt(vl_id, buf, &len, timeout)      │ │
│  │  - tte_send_rc(vl_id, data, len)               │ │
│  │  - tte_recv_rc(vl_id, buf, &len, timeout)      │ │
│  │  - tte_get_sync_status(&status)                │ │
│  │  - tte_load_schedule(table_path)               │ │
│  │  - tte_get_diagnostics(&diag)                  │ │
│  └────────────────────┬──────────────────────────┘ │
├───────────────────────┼─────────────────────────────┤
│                   内核空间                            │
│  ┌────────────────────┴──────────────────────────┐ │
│  │           tte_driver (Linux内核模块)            │ │
│  │  - 字符设备 /dev/tte0                          │ │
│  │  - ioctl: 配置/状态/诊断                        │ │
│  │  - read/write: TT/RC帧收发                     │ │
│  │  - mmap: 寄存器直接映射(可选)                   │ │
│  │  - 中断处理: 同步事件/帧到达                     │ │
│  └────────────────────┬──────────────────────────┘ │
│                       │                             │
│  ┌────────────────────┴──────────────────────────┐ │
│  │           Linux内核                             │ │
│  │  - AXI总线驱动                                  │ │
│  │  - GEM0/GEM1以太网驱动                          │ │
│  │  - I2C/UART/SDIO驱动                            │ │
│  │  - 中断控制器                                   │ │
│  └───────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────┘
```

### 10.2 关键驱动功能

```c
// tte_driver.c - 中断处理
static irqreturn_t tte_irq_handler(int irq, void *dev_id)
{
    struct tte_device *tte = dev_id;
    u32 status = ioread32(tte->regs + TTE_STATUS_OFFSET);

    if (status & TTE_STATUS_SYNC_EVENT) {
        tte->sync_events++;
        wake_up_interruptible(&tte->sync_wait);
    }

    if (status & TTE_STATUS_RX_FRAME) {
        tte_schedule_rx_work(tte);
    }

    if (status & TTE_STATUS_SYNC_LOSS) {
        tte->sync_loss_count++;
        dev_warn(tte->dev, "Sync loss detected\n");
    }

    return IRQ_HANDLED;
}

// tte_driver.c - 调度表加载
static int tte_load_schedule(struct tte_device *tte,
                              const struct tte_schedule *sched)
{
    int i;
    u32 entry_size = sched->num_entries;

    iowrite32(0, tte->regs + SCHED_CTRL_OFFSET);

    for (i = 0; i < entry_size; i++) {
        iowrite32(sched->entries[i].lo,
                  tte->regs + SCHED_TABLE_BASE + i * 8);
        iowrite32(sched->entries[i].hi,
                  tte->regs + SCHED_TABLE_BASE + i * 8 + 4);
    }

    iowrite32(entry_size, tte->regs + SCHED_TABLE_SIZE_OFFSET);
    iowrite32(SCHED_CTRL_ENABLE, tte->regs + SCHED_CTRL_OFFSET);

    return 0;
}
```

### 10.3 启动流程

```
1. Zynq BootROM → FSBL (从SD卡/QSPI加载)
2. FSBL初始化PS → 加载PL比特流 → 启动U-Boot
3. U-Boot → 加载Linux内核+设备树
4. Linux启动 → 加载TTE驱动模块
5. TTE驱动初始化:
   a. 映射AXI寄存器地址空间
   b. 注册字符设备 /dev/tte0
   c. 注册中断处理
   d. 从EEPROM读取节点配置(MAC地址、同步角色等)
   e. 从SD卡加载调度表 → 写入PL BRAM
   f. 配置VL参数 → 写入PL寄存器
   g. 启动PL TTE引擎
6. 用户应用启动 → 通过libtte库与TTE引擎交互
```

---

## 11. 诊断与状态指示

### 11.1 LED状态指示

Mizar Z7有4个PL侧LED，用于TTE状态指示：

| LED | 引脚 | 状态定义 |
|-----|------|---------|
| PL_LED1 (D6) | G14 | 同步状态 (灭=未同步, 慢闪=暂定同步, 快闪=已同步, 常亮=稳定) |
| PL_LED2 (D7) | C20 | 通道0链路 (亮=链路正常) |
| PL_LED3 (D8) | B20 | 通道1链路 (亮=链路正常) |
| PL_LED4 (D9) | H17 | 错误指示 (亮=检测到错误) |

### 11.2 按键功能

| 按键 | 引脚 | 功能 |
|------|------|------|
| PL_KEY1 (K4) | R19 | 同步角色切换 (SM→CM→SC→SM) |
| PL_KEY2 (K5) | T19 | 同步复位 (触发重新集成) |
| PL_KEY3 (K6) | J15 | 诊断触发 (输出当前状态到UART) |
| PL_KEY4 (K7) | B19 | 预留 |

### 11.3 UART诊断输出

通过USB-UART (CH340)输出TTE运行诊断信息：

```
TTE Diagnostics Output (115200 baud):
=====================================
Sync Status: STABLE
Sync Role: SM
Integration Cycle: 1234
Local Clock: 0001:2345:6789:abcd
Clock Correction: +15ns
Channel 0: LINK UP, 1000Mbps
Channel 1: LINK UP, 1000Mbps
TT Frames TX: 12345, RX: 12340
RC Frames TX: 5678, RX: 5675
BE Frames TX: 890, RX: 876
Sync Errors: 0
Clique Events: 0
=====================================
```

### 11.4 I2C EEPROM配置存储

使用板载24C32 EEPROM存储TTE节点配置参数：

| 地址 | 长度 | 内容 |
|------|------|------|
| 0x0000 | 6B | MAC地址 (通道0) |
| 0x0006 | 6B | MAC地址 (通道1) |
| 0x000C | 1B | 同步角色 (0x01=SM, 0x02=CM, 0x03=SC) |
| 0x000D | 1B | 同步域 |
| 0x000E | 1B | 同步优先级 |
| 0x0010 | 4B | 集成周期时长 (ns) |
| 0x0014 | 4B | 集群周期长度 (集成周期数) |
| 0x0018 | 4B | 最大透明时钟值 |
| 0x001C | 4B | 精度窗口 |
| 0x0020 | 32B | 调度表文件路径 (SD卡) |
| 0x0040 | 32B | VL配置文件路径 (SD卡) |
| 0x0060 | 2B | CRC-16校验 |

---

## 12. 验证策略

### 12.1 单板验证（单通道模式）

使用方案C(单通道)进行初始功能验证：

| 阶段 | 验证内容 | 方法 |
|------|----------|------|
| 1 | PHY链路建立 | PS Linux ifconfig/ethtool |
| 2 | 基本帧收发 | ping, iperf3 |
| 3 | PCF帧收发 | 自定义工具发送PCF帧 |
| 4 | 帧分类器 | 发送CT-Marker帧验证分类 |
| 5 | 时间戳精度 | 环回测试测量时间戳精度 |
| 6 | 同步状态机 | 单节点SM自同步测试 |

### 12.2 双通道验证（EMIO扩展模式）

| 阶段 | 验证内容 | 方法 |
|------|----------|------|
| 1 | 扩展PHY链路 | 验证EMIO RGMII信号完整性 |
| 2 | 双通道帧收发 | 两通道同时收发 |
| 3 | TT帧冗余 | 双通道发送同一TT帧，验证首有效策略 |
| 4 | RC帧冗余 | 序列号去重验证 |
| 5 | 通道故障切换 | 断开一个通道，验证无缝切换 |

### 12.3 多节点同步验证

搭建最小TTE网络进行端到端验证：

```
┌──────────────┐     ┌──────────────┐     ┌──────────────┐
│  Mizar Z7    │     │  TTE交换机   │     │  Mizar Z7    │
│  (SM角色)    │────►│  (CM角色)    │◄────│  (SM角色)    │
│  通道0/1     │     │              │     │  通道0/1     │
└──────────────┘     └──────┬───────┘     └──────────────┘
                            │
                     ┌──────────────┐
                     │  Mizar Z7    │
                     │  (SC角色)    │
                     │  通道0/1     │
                     └──────────────┘
```

**验证项目**：
- 冷启动流程完整性
- 稳态同步精度测量（目标：<10μs）
- 集成周期计数器一致性
- 团检测功能
- 故障注入容错测试

---

## 13. 开发路线图

### 阶段一：基础平台搭建（4周）

1. Vivado工程创建，PS7 Block Design配置
2. MMCM时钟生成验证
3. PS GEM0以太网驱动验证（通道0）
4. PS GEM1 EMIO扩展验证（通道1，如有扩展卡）
5. AXI-Lite寄存器接口实现与验证
6. LED/KEY/UART基础功能验证
7. Linux系统启动与驱动框架搭建

### 阶段二：时钟同步实现（6周）

1. 精确时间戳模块实现与校准
2. PCF帧组装与解析
3. 透明时钟机制实现
4. SM状态机实现
5. CM状态机和压缩函数实现
6. SC状态机实现
7. 团检测功能实现
8. 单元验证与集成验证

### 阶段三：流量调度实现（4周）

1. TT发送调度器实现
2. TT接收窗口检查实现
3. RC令牌桶监管器实现
4. BE流量处理实现
5. 集成周期计数器实现
6. 调度表加载与BRAM管理
7. 流量调度集成验证

### 阶段四：冗余与系统集成（4周）

1. 双通道冗余管理实现
2. TT/RC帧冗余处理
3. PS侧TTE驱动完善
4. 配置管理实现
5. 诊断和错误管理实现
6. 系统级集成验证

### 阶段五：优化与合规验证（4周）

1. 时序优化（关键路径优化，满足-1速度等级约束）
2. 同步精度测量与优化
3. 扩展板PHY信号完整性调优
4. ECSS-E-ST-50-16C合规性验证
5. SAE AS6802合规性验证
6. 长时间稳定性测试
7. 文档和交付

---

## 14. 附录

### 14.1 Mizar Z7引脚分配汇总

#### JP1扩展口 (通道1 RGMII)

| JP1引脚 | 信号 | PL引脚 | 方向 | 用途 |
|---------|------|--------|------|------|
| 1 | GPIO1_0P | N18 | O | RGMII_TX_CLK |
| 2 | GPIO1_0N | P18 | O | RGMII_TX_CLK_N |
| 3 | GPIO1_1P | R16 | O | RGMII_TXD0 |
| 4 | GPIO1_1N | R17 | O | RGMII_TXD1 |
| 5 | GPIO1_2P | T17 | O | RGMII_TXD2 |
| 6 | GPIO1_2N | R18 | O | RGMII_TXD3 |
| 7 | GPIO1_3P | T16 | O | RGMII_TX_CTL |
| 8 | GPIO1_3N | U17 | - | GND(备用) |
| 9 | GPIO1_4P | W18 | I | RGMII_RX_CLK |
| 10 | GPIO1_4N | W19 | I | RGMII_RX_CLK_N |
| 13 | GPIO1_5P | Y18 | I | RGMII_RXD0 |
| 14 | GPIO1_5N | Y19 | I | RGMII_RXD1 |
| 15 | GPIO1_6P | Y16 | I | RGMII_RXD2 |
| 16 | GPIO1_6N | Y17 | I | RGMII_RXD3 |
| 17 | GPIO1_7P | V17 | I | RGMII_RX_CTL |
| 27 | GPIO1_12P | T12 | O | MDC |
| 28 | GPIO1_12N | U12 | IO | MDIO |
| 37 | GPIO1_16P | T11 | O | PHY_RST_N |
| 29 | VCC_3V3 | - | PWR | PHY 3.3V电源 |

#### PL LED/KEY

| 信号 | PL引脚 | 功能 |
|------|--------|------|
| PL_LED1 | G14 | 同步状态 |
| PL_LED2 | C20 | 通道0链路 |
| PL_LED3 | B20 | 通道1链路 |
| PL_LED4 | H17 | 错误指示 |
| PL_KEY1 | R19 | 角色切换 |
| PL_KEY2 | T19 | 同步复位 |
| PL_KEY3 | J15 | 诊断触发 |
| PL_KEY4 | B19 | 预留 |

### 14.2 术语表

| 术语 | 全称 | 描述 |
|------|------|------|
| TTE | Time-Triggered Ethernet | 时间触发以太网 |
| PCF | Protocol Control Frame | 协议控制帧 |
| SM | Synchronization Master | 同步主站 |
| CM | Compression Master | 压缩主站 |
| SC | Synchronization Client | 同步客户端 |
| TT | Time-Triggered | 时间触发流量 |
| RC | Rate-Constrained | 速率受限流量 |
| BE | Best-Effort | 尽力而为流量 |
| VL | Virtual Link | 虚拟链路 |
| VL-ID | Virtual Link Identifier | 虚拟链路标识符 |
| CT-Marker | Critical Traffic Marker | 关键流量标记 |
| BAG | Bandwidth Allocation Gap | 带宽分配间隙 |
| EMIO | Extended MIO | 扩展多路复用IO |
| RGMII | Reduced Gigabit MII | 简化千兆媒体独立接口 |
| 1FT | Single Fault Tolerant | 单故障容错 |
| 2FT | Dual Fault Tolerant | 双故障容错 |
| MMCM | Mixed-Mode Clock Manager | 混合模式时钟管理器 |

### 14.3 参考标准与文档

| 文档 | 描述 |
|------|------|
| ECSS-E-ST-50-16C | Space Engineering - Time-Triggered Ethernet |
| SAE AS6802 | Time-Triggered Ethernet |
| IEEE 802.3 | Ethernet Standard |
| ARINC 664 Part 7 | Avionics Full-Duplex Switched Ethernet |
| UG585 | Zynq-7000 SoC Technical Reference Manual |
| DS187 | Zynq-7000 SoC Data Sheet |
| Mizar-Z7用户手册 | 微相科技Mizar Z7开发板文档 |

### 14.4 关键公式汇总

**最大透明时钟**：
```
max_transparent_clock = MAX_PCF_LATENCY + (MAX_BE_SHUFFLING + PCF_SHUFFLING) × PCF_num_hops + T_PCF_reception
```

**精度参数**：
```
precision = FACTOR × MAX_PCF_JITTER + 2 × DRIFT_INT × nEsNumUnstableCycles
其中: FACTOR = 8/3 (1FT) 或 4 (2FT)
      DRIFT_INT = OSC_PPM × T_INT
```

**TT最小间隔**：
```
min_gap = vl1_duration + IFG + Preamble + SFD
```

**持久点时间**：
```
permanence_point = reception_point + (max_transparent_clock - transparent_clock_value)
```

**MMCM输出频率**：
```
f_CLKOUT = f_CLKIN × CLKFBOUT_MULT_F / (CLKOUTx_DIVIDE × 1.000)
```