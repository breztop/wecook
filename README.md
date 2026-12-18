# wecook

两座海岛厨房，支持单人挑战、不限时练习、同屏双人和[局域网双人](docs/network/README.md)。

## 启动

首次克隆后，在仓库根目录运行以下命令。

```sh
git lfs install --local
git lfs pull
git submodule update --init -- deps/netlink
python3 scripts/sync_netlink.py
```

用 Godot 4.8 打开 [wecook/project.godot](wecook/project.godot)，等待导入完成后按 **F5**。

- **Play** 进入地图，点击岛屿或用左右键选关，再选 **Practice**、**Local duo** 或 **Play solo**。
- **LAN co-op** 进入大厅，创建房间或输入房主 IP 加入。
- 在主页或地图按 **Enter** 开始单人挑战，按 **T** 进入练习。

[玩法与键位](docs/level_integration.md#操作与第一关流程示例) · [工程目录](docs/README.md#工作区目录) · [文档索引](docs/README.md) · [协作约定](AGENTS.md)

## 验证

[测试命令与预览生成](docs/level_integration.md#验证) · [NetLink 联调](docs/network/README.md#netlink-联调)
