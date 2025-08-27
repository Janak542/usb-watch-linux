#include <linux/module.h>
#include <linux/kernel.h>
#include <linux/usb.h>
#include <linux/miscdevice.h>
#include <linux/fs.h>
#include <linux/uaccess.h>
#include <linux/slab.h>
#include <linux/wait.h>
#include <linux/list.h>
#include <linux/poll.h>

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Janak Vaghela");
MODULE_DESCRIPTION("USB add/remove event stream with full device info via /dev/usb_events");

#define MSG_MAX 512

// Event structure
struct usb_evt_msg {
    struct list_head list;
    size_t len;
    char data[MSG_MAX];
};

static LIST_HEAD(evt_queue);
static spinlock_t qlock;
static wait_queue_head_t wq;

static struct notifier_block usb_nb;

// Enqueue a USB event message
static void enqueue_event(const char *buf, size_t len)
{
    struct usb_evt_msg *m = kmalloc(sizeof(*m), GFP_KERNEL);
    if (!m) return;
    if (len > MSG_MAX - 1) len = MSG_MAX - 1;
    memcpy(m->data, buf, len);
    m->data[len] = '\0';
    m->len = len;
    spin_lock(&qlock);
    list_add_tail(&m->list, &evt_queue);
    spin_unlock(&qlock);
    wake_up_interruptible(&wq);
}

// USB notifier callback
static int usb_event_cb(struct notifier_block *nb, unsigned long action, void *data)
{
    struct usb_device *udev = data;
    char msg[MSG_MAX];
    int n;

    if (!udev)
        return NOTIFY_OK;

    // Read strings safely
    const char *manufacturer = udev->manufacturer ? udev->manufacturer : "unknown";
    const char *product_str  = udev->product ? udev->product : "unknown";
    const char *serial       = udev->serial ? udev->serial : "unknown";


    const char *action_str = (action == USB_DEVICE_ADD) ? "ADD" : "REMOVE";

    n = snprintf(msg, sizeof(msg),
        "%s VID=%04x PID=%04x BUS=%d DEV=%d SPEED=%dMb MANUFACTURER=%s PRODUCT=%s SERIAL=%s\n",
        action_str,
        le16_to_cpu(udev->descriptor.idVendor),
        le16_to_cpu(udev->descriptor.idProduct),
        udev->bus->busnum,
        udev->devnum,
        udev->speed * 100,   // approximate Mbps
        manufacturer,
        product_str,
        serial
    );

    enqueue_event(msg, n);

    return NOTIFY_OK;
}

// Character device read
static ssize_t dev_read(struct file *f, char __user *ubuf, size_t len, loff_t *off)
{
    struct usb_evt_msg *m;
    ssize_t ret;

    if (list_empty(&evt_queue)) {
        if (f->f_flags & O_NONBLOCK)
            return -EAGAIN;
        if (wait_event_interruptible(wq, !list_empty(&evt_queue)))
            return -ERESTARTSYS;
    }

    spin_lock(&qlock);
    if (list_empty(&evt_queue)) {
        spin_unlock(&qlock);
        return 0;
    }
    m = list_first_entry(&evt_queue, struct usb_evt_msg, list);
    list_del(&m->list);
    spin_unlock(&qlock);

    if (len < m->len) {
        ret = -EINVAL;
    } else if (copy_to_user(ubuf, m->data, m->len)) {
        ret = -EFAULT;
    } else {
        ret = m->len;
    }

    kfree(m);
    return ret;
}

static __poll_t dev_poll(struct file *f, poll_table *wait)
{
    __poll_t mask = 0;
    poll_wait(f, &wq, wait);
    spin_lock(&qlock);
    if (!list_empty(&evt_queue))
        mask |= POLLIN | POLLRDNORM;
    spin_unlock(&qlock);
    return mask;
}

static const struct file_operations fops = {
    .owner = THIS_MODULE,
    .read  = dev_read,
    .poll  = dev_poll,
};

static struct miscdevice usb_events_dev = {
    .minor = MISC_DYNAMIC_MINOR,
    .name  = "usb_events",
    .fops  = &fops,
    .mode  = 0666,  // world-readable
};

static int __init usb_events_init(void)
{
    spin_lock_init(&qlock);
    init_waitqueue_head(&wq);

    misc_register(&usb_events_dev);

    usb_nb.notifier_call = usb_event_cb;
    usb_register_notify(&usb_nb);

    printk(KERN_INFO "usb_events: loaded, /dev/usb_events created\n");
    return 0;
}

static void __exit usb_events_exit(void)
{
    struct usb_evt_msg *m, *tmp;

    usb_unregister_notify(&usb_nb);
    misc_deregister(&usb_events_dev);

    spin_lock(&qlock);
    list_for_each_entry_safe(m, tmp, &evt_queue, list) {
        list_del(&m->list);
        kfree(m);
    }
    spin_unlock(&qlock);

    printk(KERN_INFO "usb_events: unloaded\n");
}

module_init(usb_events_init);
module_exit(usb_events_exit);
