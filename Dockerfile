FROM arm64v8/ros:noetic-ros-base

ENV DEBIAN_FRONTEND=noninteractive

# 1. 换源 (使用通配符，且允许文件不存在时不报错)
RUN sed -i 's/ports.ubuntu.com/mirrors.tuna.tsinghua.edu.cn/g' /etc/apt/sources.list && \
    sh -c 'sed -i "s/packages.ros.org/mirrors.tuna.tsinghua.edu.cn/g" /etc/apt/sources.list.d/ros*.list || true'

# 2. 安装编译依赖、Rviz 以及矩阵转换包
# [关键修复] 临时取消代理环境变量，防止 apt 连清华源时被局域网代理卡死 (502/Timeout)
RUN unset http_proxy https_proxy && \
    apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    cmake \
    git \
    wget \
    curl \
    libpcl-dev \
    ros-noetic-pcl-ros \
    ros-noetic-pcl-conversions \
    ros-noetic-eigen-conversions \
    ros-noetic-tf-conversions \
    ros-noetic-rviz \
    libgoogle-glog-dev \
    libgflags-dev \
    libatlas-base-dev \
    libsuitesparse-dev \
    python3-catkin-tools \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# 3. 编译并安装 Livox-SDK2 (作为底层系统库，安装到 /usr/local)
WORKDIR /root/workspace
RUN git clone https://github.com/Livox-SDK/Livox-SDK2.git && \
    cd Livox-SDK2 && mkdir -p build && cd build && \
    cmake .. && make -j4 && make install && ldconfig

# 4. 创建工作空间并拉取源码
WORKDIR /root/catkin_ws/src
RUN git clone --recursive https://github.com/hku-mars/FAST_LIO.git && \
    git clone https://github.com/Livox-SDK/livox_ros_driver2.git

# 5. [关键修复] 修正 livox_ros_driver2 目录结构
# 提取 ROS1 专用的 package_ROS1.xml 为标准的 package.xml，让 Catkin 能够识别
WORKDIR /root/catkin_ws/src/livox_ros_driver2
RUN cp package_ROS1.xml package.xml

# 6. [关键修复] 强行修改 FAST_LIO 源码使其兼容 livox_ros_driver2
WORKDIR /root/catkin_ws/src/FAST_LIO
RUN sed -i 's/livox_ros_driver/livox_ros_driver2/g' CMakeLists.txt && \
    sed -i 's/livox_ros_driver/livox_ros_driver2/g' package.xml && \
    find . -type f \( -name "*.h" -o -name "*.hpp" -o -name "*.cpp" \) | xargs sed -i 's/livox_ros_driver/livox_ros_driver2/g'

# 7. 编译工作空间
# [关键修复] 添加 -DROS_EDITION=ROS1 宏定义，告诉驱动2以 ROS1 模式编译
WORKDIR /root/catkin_ws
RUN /bin/bash -c "source /opt/ros/noetic/setup.bash && \
    catkin_make -DROS_EDITION=ROS1 -j4"

# 8. 环境配置
RUN echo "source /opt/ros/noetic/setup.bash" >> /root/.bashrc && \
    echo "source /root/catkin_ws/devel/setup.bash" >> /root/.bashrc

WORKDIR /root/catkin_ws
CMD ["bash"]