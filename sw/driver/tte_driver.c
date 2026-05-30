#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/init.h>
#include <linux/fs.h>
#include <linux/cdev.h>
#include <linux/device.h>
#include <linux/slab.h>
#include <linux/uaccess.h>
#include <linux/io.h>
#include <linux/interrupt.h>
#include <linux/wait.h>
#include <linux/sched.h>
#include <linux/spinlock.h>
#include <linux/of.h>
#include <linux/platform_device.h>
#include "tte_driver.h"

#define DRIVER_NAME "tte_driver"
#define DRIVER_VERSION "1.0.0"

struct tte_device {
    void __iomem *regs;
    struct cdev cdev;
    struct class *class;
    struct device *dev;
    dev_t dev_num;
    int irq;
    wait_queue_head_t rx_wait;
    wait_queue_head_t sync_wait;
    spinlock_t tx_lock;
    spinlock_t reg_lock;
    struct tte_diagnostics diag_cache;
};

static struct tte_device *tte_dev;

static inline void tte_reg_write(struct tte_device *tte, u32 offset, u32 val)
{
    unsigned long flags;
    spin_lock_irqsave(&tte->reg_lock, flags);
    writel(val, tte->regs + offset);
    spin_unlock_irqrestore(&tte->reg_lock, flags);
}

static inline u32 tte_reg_read(struct tte_device *tte, u32 offset)
{
    return readl(tte->regs + offset);
}

static irqreturn_t tte_irq_handler(int irq, void *dev_id)
{
    struct tte_device *tte = dev_id;
    u32 status = tte_reg_read(tte, REG_TTE_STATUS);

    if (status & TTE_STATUS_SYNC_STABLE) {
        wake_up_interruptible(&tte->sync_wait);
    }

    return IRQ_HANDLED;
}

static int tte_open(struct inode *inode, struct file *filp)
{
    filp->private_data = tte_dev;
    return 0;
}

static int tte_release(struct inode *inode, struct file *filp)
{
    return 0;
}

static long tte_ioctl(struct file *filp, unsigned int cmd, unsigned long arg)
{
    struct tte_device *tte = filp->private_data;
    int ret = 0;

    switch (cmd) {
    case TTE_IOC_SET_SYNC_ROLE: {
        unsigned int role;
        if (copy_from_user(&role, (unsigned int __user *)arg, sizeof(role)))
            return -EFAULT;
        tte_reg_write(tte, REG_SYNC_ROLE, role);
        break;
    }

    case TTE_IOC_SET_SYNC_DOMAIN: {
        unsigned int domain;
        if (copy_from_user(&domain, (unsigned int __user *)arg, sizeof(domain)))
            return -EFAULT;
        tte_reg_write(tte, REG_SYNC_DOMAIN, domain);
        break;
    }

    case TTE_IOC_SET_CHANNEL_MASK: {
        unsigned int mask;
        if (copy_from_user(&mask, (unsigned int __user *)arg, sizeof(mask)))
            return -EFAULT;
        tte_reg_write(tte, REG_CHANNEL_MASK, mask);
        break;
    }

    case TTE_IOC_GET_SYNC_STATUS: {
        struct tte_sync_status status;
        u32 sync_st = tte_reg_read(tte, REG_SYNC_STATUS);
        u32 cycle = tte_reg_read(tte, REG_INTEGRATION_CYCLE);
        u32 clk_hi = tte_reg_read(tte, REG_LOCAL_CLOCK_HI);
        u32 clk_lo = tte_reg_read(tte, REG_LOCAL_CLOCK_LO);
        u32 corr = tte_reg_read(tte, REG_CLOCK_CORRECTION);

        status.sync_state = sync_st & 0xF;
        status.integration_cycle = cycle & 0xFFFF;
        status.local_clock = ((u64)clk_hi << 32) | clk_lo;
        status.clock_correction = (s32)corr;

        if (copy_to_user((struct tte_sync_status __user *)arg,
                         &status, sizeof(status)))
            return -EFAULT;
        break;
    }

    case TTE_IOC_GET_LOCAL_CLOCK: {
        u64 clock_val;
        u32 clk_hi = tte_reg_read(tte, REG_LOCAL_CLOCK_HI);
        u32 clk_lo = tte_reg_read(tte, REG_LOCAL_CLOCK_LO);
        clock_val = ((u64)clk_hi << 32) | clk_lo;
        if (copy_to_user((u64 __user *)arg, &clock_val, sizeof(clock_val)))
            return -EFAULT;
        break;
    }

    case TTE_IOC_GET_DIAG: {
        tte->diag_cache.sync_error_count = tte_reg_read(tte, REG_DIAG_SYNC_ERR);
        tte->diag_cache.clique_event_count = tte_reg_read(tte, REG_DIAG_CLIQUE);
        tte->diag_cache.tt_error_count = tte_reg_read(tte, REG_DIAG_TT_ERR);
        tte->diag_cache.rc_error_count = tte_reg_read(tte, REG_DIAG_RC_ERR);

        if (copy_to_user((struct tte_diagnostics __user *)arg,
                         &tte->diag_cache, sizeof(tte->diag_cache)))
            return -EFAULT;
        break;
    }

    case TTE_IOC_LOAD_SCHEDULE: {
        struct tte_schedule hdr;
        if (copy_from_user(&hdr, (struct tte_schedule __user *)arg,
                           sizeof(hdr) - sizeof(hdr.entries)))
            return -EFAULT;

        tte_reg_write(tte, REG_SCHED_CTRL, 0);
        tte_reg_write(tte, REG_SCHED_TABLE_SIZE, hdr.num_entries);
        tte_reg_write(tte, REG_CLUSTER_CYCLE_LEN, hdr.cluster_cycle_len);
        tte_reg_write(tte, REG_SCHED_CTRL, 1);
        break;
    }

    case TTE_IOC_SET_VL_CONFIG: {
        struct tte_vl_config cfg;
        if (copy_from_user(&cfg, (struct tte_vl_config __user *)arg,
                           sizeof(cfg)))
            return -EFAULT;
        break;
    }

    default:
        ret = -ENOTTY;
        break;
    }

    return ret;
}

static ssize_t tte_read(struct file *filp, char __user *buf,
                        size_t count, loff_t *f_pos)
{
    return -EAGAIN;
}

static ssize_t tte_write(struct file *filp, const char __user *buf,
                         size_t count, loff_t *f_pos)
{
    return -EAGAIN;
}

static const struct file_operations tte_fops = {
    .owner          = THIS_MODULE,
    .open           = tte_open,
    .release        = tte_release,
    .unlocked_ioctl = tte_ioctl,
    .read           = tte_read,
    .write          = tte_write,
};

static int tte_probe(struct platform_device *pdev)
{
    struct resource *res;
    int ret;

    tte_dev = devm_kzalloc(&pdev->dev, sizeof(*tte_dev), GFP_KERNEL);
    if (!tte_dev)
        return -ENOMEM;

    res = platform_get_resource(pdev, IORESOURCE_MEM, 0);
    tte_dev->regs = devm_ioremap_resource(&pdev->dev, res);
    if (IS_ERR(tte_dev->regs))
        return PTR_ERR(tte_dev->regs);

    tte_dev->irq = platform_get_irq(pdev, 0);
    if (tte_dev->irq > 0) {
        ret = devm_request_irq(&pdev->dev, tte_dev->irq,
                               tte_irq_handler, 0,
                               TTE_IRQ_NAME, tte_dev);
        if (ret)
            dev_warn(&pdev->dev, "Failed to request IRQ\n");
    }

    ret = alloc_chrdev_region(&tte_dev->dev_num, 0, 1, TTE_DEVICE_NAME);
    if (ret)
        return ret;

    cdev_init(&tte_dev->cdev, &tte_fops);
    tte_dev->cdev.owner = THIS_MODULE;
    ret = cdev_add(&tte_dev->cdev, tte_dev->dev_num, 1);
    if (ret)
        goto err_cdev;

    tte_dev->class = class_create(THIS_MODULE, TTE_CLASS_NAME);
    if (IS_ERR(tte_dev->class)) {
        ret = PTR_ERR(tte_dev->class);
        goto err_class;
    }

    tte_dev->dev = device_create(tte_dev->class, &pdev->dev,
                                  tte_dev->dev_num, tte_dev,
                                  TTE_DEVICE_NAME);
    if (IS_ERR(tte_dev->dev)) {
        ret = PTR_ERR(tte_dev->dev);
        goto err_device;
    }

    init_waitqueue_head(&tte_dev->rx_wait);
    init_waitqueue_head(&tte_dev->sync_wait);
    spin_lock_init(&tte_dev->tx_lock);
    spin_lock_init(&tte_dev->reg_lock);

    tte_reg_write(tte_dev, REG_TTE_CTRL, TTE_CTRL_RESET);
    msleep(10);
    tte_reg_write(tte_dev, REG_TTE_CTRL, TTE_CTRL_ENABLE);

    platform_set_drvdata(pdev, tte_dev);
    dev_info(&pdev->dev, "TTE driver initialized\n");
    return 0;

err_device:
    class_destroy(tte_dev->class);
err_class:
    cdev_del(&tte_dev->cdev);
err_cdev:
    unregister_chrdev_region(tte_dev->dev_num, 1);
    return ret;
}

static int tte_remove(struct platform_device *pdev)
{
    struct tte_device *tte = platform_get_drvdata(pdev);

    tte_reg_write(tte, REG_TTE_CTRL, 0);
    device_destroy(tte->class, tte->dev_num);
    class_destroy(tte->class);
    cdev_del(&tte->cdev);
    unregister_chrdev_region(tte->dev_num, 1);

    dev_info(&pdev->dev, "TTE driver removed\n");
    return 0;
}

static const struct of_device_id tte_of_match[] = {
    { .compatible = "tte,mizar-z7-tte" },
    { }
};
MODULE_DEVICE_TABLE(of, tte_of_match);

static struct platform_driver tte_driver = {
    .probe  = tte_probe,
    .remove = tte_remove,
    .driver = {
        .name = DRIVER_NAME,
        .of_match_table = tte_of_match,
    },
};

module_platform_driver(tte_driver);

MODULE_AUTHOR("TTE Project");
MODULE_DESCRIPTION("TTE Endpoint Driver for Mizar Z7");
MODULE_VERSION(DRIVER_VERSION);
MODULE_LICENSE("GPL");
