#!/bin/bash

# --- 1. 检查并安装依赖库 ---
REQUIRED_PKGS=("libevdev-dev" "gcc" "python3-dev")
MISSING_PKGS=()

echo "正在检查系统依赖..."
for pkg in "${REQUIRED_PKGS[@]}"; do
    if dpkg -l | grep -qw "$pkg"; then
        echo " [OK] $pkg 已安装"
    else
        echo " [..] $pkg 未安装"
        MISSING_PKGS+=("$pkg")
    fi
done

if [ ${#MISSING_PKGS[@]} -ne 0 ]; then
    echo "正在安装缺失的库: ${MISSING_PKGS[*]}..."
    sudo apt update
    sudo apt install -y "${MISSING_PKGS[@]}"
fi

set -e

# --- 2. 检查当前用户组权限 ---
if groups $USER | grep &>/dev/null "\binput\b"; then
    echo " [OK] 用户 $USER 已在 input 组内"
else
    echo " [..] 用户 $USER 不在 input 组，正在添加..."
    sudo usermod -a -G input $USER
    echo " [!] 已将用户加入 input 组，注销并重新登录后权限才会完全生效"
fi

# --- 3. 设备检测逻辑 ---
get_event_devices() {
    ls /dev/input/event* 2>/dev/null | sort
}

before_events=$(get_event_devices)

echo -e "\n--------------------------------------------------"
echo -e "请将遥控器设备插入电脑..."
read -p "插入完成后按【回车】继续..."

after_events=$(get_event_devices)

# 获取新增的设备路径
new_events=$(comm -13 <(echo "$before_events") <(echo "$after_events"))

# 判断是否找到新增设备
if [ -z "$new_events" ]; then
    echo -e "\n❌ 未检测到新增的 event 设备！请检查："
    echo "  1. 遥控器是否正确插入"
    echo "  2. 遥控器是否被系统识别（可运行 lsusb 查看）"
else
    echo -e "\n✅ 检测到新增设备："
    for dev in $new_events; do
        echo -e "   - \033[32m$dev\033[0m"
        # 为新增设备添加读写权限
        sudo chmod a+rw "$dev"
        echo "     已添加读写权限 (chmod a+rw)"
    done

    echo -e "\n--------------------------------------------------"
    echo -e "配置完成！现在你可以运行 ROS2 节点了。"
    echo -e "建议验证命令: sudo evtest $(echo $new_events | awk '{print $1}')"
fi


# #!/bin/bash
# sudo apt install -y  libevdev-dev gcc python3-dev

# set -e


# get_event_devices() {
#     ls /dev/input/event* 2>/dev/null | sort
# }

# before_events=$(get_event_devices)

# echo -e "\n请将遥控器设备插入电脑..."

# read -p "插入完成后按【回车】继续..."

# after_events=$(get_event_devices)

# new_event=$(comm -13 <(echo "$before_events") <(echo "$after_events"))

# # 判断是否找到新增设备
# if [ -z "$new_event" ]; then
#     echo "❌ 未检测到新增的 event 设备！请检查："
#     echo "  1. 遥控器是否正确插入"
#     echo "  2. 遥控器是否被系统识别（可执行 lsusb 查看）"
# else
#     echo -e "✅ 遥控器对应的 event 设备：\033[32m$new_event\033[0m"
#     # 额外提示验证方法
#     echo -e "\n验证方法（执行以下命令，操作遥控器看是否有事件输出）："
#     echo "sudo evtest $new_event"
# fi

# sudo usermod -a -G input $USER
# sudo chmod a+rw /dev/input/event17