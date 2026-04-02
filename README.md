# Noetic_Fast-LIO_NX

本项目目标是在Nvidia Jetson Orin NX 16GB上面部署一个包含Noetic 版本ROS 以及Fast-LIO
因为NX上没有VPN，而且不想在NX上在命令行里面配置Clash，所以研究了利用Clash局域网共享来实现NX联网的路线：
首先宿主机要连接和PC相同的WiFi：
```
sudo nmcli dec wifi connect "WiFi名字" password "密码"
```
确保宿主机和PC处于同一网络，获取PC的IP，比如我的为```192.168.1.106 ```，我的Clash端口号为 ``` 7897```，下一步

宿主机运行：
```
export http_proxy="http://192.168.1.106:7897"
export https_proxy="http://192.168.1.106:7897"
```
Dockerfile写为：
~~~

~~~


然后运行：
```
sudo env DOCKER_BUILDKIT=0 docker build --network host \
  --build-arg http_proxy=http://192.168.1.106:7897 \
  --build-arg https_proxy=http://192.168.1.106:7897 \
  -t fast-lio-nx:v1.0 .
```

