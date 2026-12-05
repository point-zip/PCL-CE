// 本 fork 的构建覆盖：关闭 Minecraft 下载 / 安装 / 修复 / 整合包安装的地区限制。
//
// 上游重构（Avalonia 版）把原先的 Modules\Minecraft\RestrictedFeaturePolicy.cs 换成了
// PCL.Core\App\Region\RegionPolicy.cs，因此这里改为覆盖 RegionPolicy：
// Directory.Build.targets 会把上游那份文件从编译项中移除，并改编译本文件。
//
// 两点刻意为之：
// 1. 保持与上游完全一致的公共 API（RegionClassification / RegionSignals / RegionAssessment /
//    RegionPolicy.Evaluate / RegionPolicy.ReadWindowsSignals），这样上游以后新增的调用点都会
//    自动落到本实现上，无需再次修改；
// 2. PCL.Core.Test/RegionPolicyTest.cs 断言的是上游的判定行为，已在 Directory.Build.targets
//    中一并从测试项目的编译项里移除。

using System;
using PCL.Core.Platform;

namespace PCL.Core.App.Region;

public enum RegionClassification
{
    Unknown,
    Other,
    Mainland
}

public sealed record RegionSignals(
    string? GeoName,
    bool GeoNameAvailable,
    string? TimeZoneId,
    bool TimeZoneAvailable);

public sealed record RegionAssessment(RegionClassification Classification, string Reason)
{
    public bool IsRestricted => Classification == RegionClassification.Mainland;
}

public static class RegionPolicy
{
    /// <summary>
    ///     上游 RegionPolicy 的覆盖实现：无论信号如何，一律判定为“不受限”。
    /// </summary>
    public static RegionAssessment Evaluate(RegionSignals signals)
    {
        ArgumentNullException.ThrowIfNull(signals);
        return new RegionAssessment(RegionClassification.Other, "fork-unrestricted");
    }

    public static RegionSignals ReadWindowsSignals()
    {
        return ApplicationRuntime.Current.Platform.Region.ReadSignals();
    }
}
