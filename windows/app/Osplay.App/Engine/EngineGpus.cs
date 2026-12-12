using Osplay.App.Interop;

namespace Osplay.App.Engine;

/// <summary>A GPU the virtual displays can render on (issue #64).</summary>
internal sealed record GpuInfo(string Name, bool HasH264Encoder);

/// <summary>This PC's hardware GPUs, as the Virtual Display Driver's GPU setting names them.</summary>
internal static unsafe class EngineGpus
{
    public static Task<IReadOnlyList<GpuInfo>> ListAsync() => Native.Run<IReadOnlyList<GpuInfo>>(() =>
    {
        var buffer = new NativeGpu[NativeSizes.MaxGpus];
        nuint count;
        fixed (NativeGpu* gpus = buffer)
        {
            if (NativeMethods.ListGpus(gpus, (nuint)buffer.Length, &count) != EngineResult.Ok)
            {
                return [];
            }
            var result = new List<GpuInfo>();
            for (int i = 0; i < (int)Math.Min(count, (nuint)buffer.Length); i++)
            {
                NativeGpu* gpu = &gpus[i];
                result.Add(new GpuInfo(Utf8.Read(gpu->Name, NativeSizes.GpuNameSize), gpu->HasH264Encoder != 0));
            }
            return result;
        }
    });
}
