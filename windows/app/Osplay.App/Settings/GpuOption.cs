using Osplay.App.Connection;
using Osplay.App.Engine;

namespace Osplay.App.Settings;

/// <summary>A choice in the virtual display GPU picker: the engine's GPU name (empty for automatic).</summary>
public sealed record GpuOption(string Value, string Name)
{
    /// <summary>
    /// Automatic first, then each GPU, marked when it has no hardware H.264 encoder. A stored choice
    /// that is no longer present stays listed, so the picker still shows what the user chose.
    /// </summary>
    internal static IReadOnlyList<GpuOption> For(IReadOnlyList<GpuInfo> gpus, string stored)
    {
        var options = new List<GpuOption> { new(string.Empty, Localization.Strings.SettingsGpuAutomatic) };
        foreach (GpuInfo gpu in gpus)
        {
            options.Add(new GpuOption(
                gpu.Name,
                gpu.HasH264Encoder ? gpu.Name : LocalizedText.Format(Localization.Strings.SettingsGpuNoEncoder, gpu.Name)));
        }
        if (stored.Length > 0 && gpus.All(gpu => gpu.Name != stored))
        {
            options.Add(new GpuOption(stored, LocalizedText.Format(Localization.Strings.SettingsGpuMissing, stored)));
        }
        return options;
    }

    /// <summary>The GPUs for the diagnostics report, e.g. "AMD Radeon(TM) Graphics (H.264); NVIDIA GeForce GT 630 (no H.264)".</summary>
    internal static string Describe(IReadOnlyList<GpuInfo> gpus) =>
        gpus.Count == 0
            ? "none listed"
            : string.Join("; ", gpus.Select(gpu => $"{gpu.Name} ({(gpu.HasH264Encoder ? "H.264" : "no H.264")})"));
}
