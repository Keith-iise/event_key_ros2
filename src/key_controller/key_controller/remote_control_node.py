import rclpy
from rclpy.node import Node
from std_msgs.msg import String
import evdev
import os
import threading

class MultiGrabberNode(Node):
    def __init__(self):
        super().__init__('multi_grabber_node')
        self.publisher_ = self.create_publisher(String, '/remote_button', 10)
        self.devices = []

        search_path = '/dev/input/by-id/'
        if not os.path.exists(search_path):
            self.get_logger().error(f"路径不存在: {search_path}")
            return

        # 核心修改：增加 'event' 过滤，排除掉那些会导致 Errno 25 的非 event 节点
        all_lintx_nodes = [
            os.path.join(search_path, f) 
            for f in os.listdir(search_path) 
            if 'LinTx' in f and 'event' in f
        ]
        self.key_dict = {
            79: 1,
            80: 2,
            81: 3,
            75: 4,
            76: 5,
            77: 6,
        }

        if not all_lintx_nodes:
            self.get_logger().error("未找到任何 LinTx event 节点！")
            return

        for path in all_lintx_nodes:
            try:
                # 再次确认是软链接指向的真实设备
                real_path = os.path.realpath(path)
                dev = evdev.InputDevice(real_path)
                
                # 锁定设备，防止回显到终端
                dev.grab()
                self.devices.append(dev)
                self.get_logger().info(f'成功锁定遥控器接口: {path} -> {real_path}')
                
                # 为每个成功锁定的设备开启监听线程
                t = threading.Thread(target=self.listener, args=(dev,), daemon=True)
                t.start()
                
            except PermissionError:
                self.get_logger().error(f'权限不足！请执行: sudo chmod 666 {path}')
            except Exception as e:
                self.get_logger().warn(f'跳过接口 {path}, 原因: {e}')

        # self.get_logger().info('！！！锁定完成，终端现在应该是安静的了！！！')

    def listener(self, dev):
        # 使用 try-except 包裹循环，防止单个设备断开导致节点崩溃
        try:
            for event in dev.read_loop():
                if event.type == evdev.ecodes.EV_KEY and event.value == 1:
                    msg = String()
                    msg.data = f"{self.key_dict[event.code]}"
                    self.publisher_.publish(msg)
                    # 这里的 print 依然会有，但你应该能看到它带格式了
                    # print(f"\n[Captured] {dev.name} | {msg.data} , code_type:{type(event.code)}")
        except Exception as e:
            self.get_logger().error(f"设备 {dev.name} 监听中断: {e}")

    def __del__(self):
        self.cleanup()

    def cleanup(self):
        for dev in self.devices:
            try:
                dev.ungrab()
                self.get_logger().info(f'释放设备: {dev.name}')
            except:
                pass
        self.devices.clear()

def main(args=None):
    rclpy.init(args=args)
    node = MultiGrabberNode()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        node.get_logger().info('收到中断信号，正在退出...')
    finally:
        node.cleanup()
        node.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()