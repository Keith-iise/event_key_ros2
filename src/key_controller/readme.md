启动方式：

# MultiGrabberNode - 多遥控器按键监听节点
该节点基于ROS 2开发，用于监听多个LinTx系列遥控器设备的按键事件，并将按键信息发布到指定ROS 2话题中，支持多设备并发监听且具备完善的异常处理机制。

## 功能特性
- 自动扫描 `/dev/input/by-id/` 路径下所有包含`LinTx`标识的event类输入设备
- 为每个识别到的遥控器设备创建独立监听线程，支持多设备并发监听
- 捕获按键按下事件并映射为数字编码，发布到ROS 2话题
- 自动锁定设备防止按键事件回显到终端，退出时自动释放设备
- 完善的异常处理：权限检查、设备断开重连容错、节点优雅退出

## 依赖环境
### 系统依赖
```bash
sudo apt install -y libevdev-dev gcc python3-dev
```

### Python依赖
```bash
pip install evdev
```

### ROS 2依赖
- rclpy (ROS 2 Python客户端库)
- std_msgs (标准消息类型)

## 节点信息
| 项目                | 详情                                                                 |
|---------------------|----------------------------------------------------------------------|
| 节点名称            | `multi_grabber_node`                                                 |
| 发布话题            | `/remote_button` (消息类型：std_msgs/String)                         |
| 监听设备路径        | `/dev/input/by-id/` (筛选包含`LinTx`和`event`的设备文件)             |
| 按键映射关系       | 79→1、80→2、81→3、75→4、76→5、77→6                                    |

## 使用方法
### 1. 权限配置
一键配置event设备权限
```bash
port_configuration.sh 
```
或者手动配置
```bash
# 添加用户到input组（需重新登录生效）
sudo usermod -a -G input $USER
# 为设备文件添加临时读写权限
sudo chmod 666 /dev/input/event*
```

### 2. 运行节点
```python
# 或在ROS 2包中运行
ros2 run key_controller key_controller 
```

### 3. 验证功能
订阅话题查看按键输出：
```bash
ros2 topic echo /remote_button
```
操作遥控器按键，终端会显示对应的数字编码（如1、2、3等）。

## 常见问题
1. **权限不足报错**：执行`sudo chmod 666 /dev/input/by-id/*LinTx*`临时解决，或添加udev规则永久授权
2. **设备未找到**：检查遥控器是否正确连接，执行`ls /dev/input/by-id/`确认存在LinTx相关设备
3. **节点崩溃**：单个设备断开不会导致整体崩溃，线程级异常捕获保证节点稳定性

## 总结
1. 该节点核心功能是监听LinTx遥控器按键并将按键编码发布到`/remote_button`话题，按键编码映射为1-6数字
2. 运行前需配置input设备权限，确保节点能访问遥控器设备文件
3. 支持多设备并发监听，具备完善的异常处理和资源清理机制，保证节点稳定运行