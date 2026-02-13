# PATCH-1 分支排查说明（KernelSU 频繁报错）

由于不同内核分支经常会额外合入安全、挂载、权限相关补丁，`KernelSU Manager` 进入后频繁报错，通常不是单点问题，而是以下几类改动叠加导致：

1. **`security/` 与 LSM（SELinux）相关改动**：可能影响 KSU 的权限授予链路。
2. **`fs/overlayfs`、`mount` 相关改动**：可能导致模块挂载、镜像挂载行为异常。
3. **`cred` / `task` 结构相关改动**：可能影响 KSU 的进程提权或上下文切换逻辑。
4. **和其他 root 方案并存补丁**（如 susfs / sucompat / apatch 思路补丁）：可能与 KSU patch 冲突。

本仓库提供了一个快速分析脚本：

```bash
scripts/analyze_patch_branch.sh <repo_url> <branch> [base_branch]
```

示例：

```bash
scripts/analyze_patch_branch.sh \
  https://github.com/vc-teahouse/android_kernel_oppo_msm8937.git \
  PATCH-1 \
  lineage-17.1
```

脚本会输出：

- PATCH-1 的新增提交列表
- 文件级 diff 统计
- KSU/SELinux/安全相关的触达文件
- diff 中的高风险 API 命中（用于快速人工审查）

> 建议：先把 PATCH-1 与原版分支做最小集合 cherry-pick 对比，优先验证 `security/` 和 `fs/` 目录改动，再逐步恢复其余 patch。
