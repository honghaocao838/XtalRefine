using System.Reflection.Metadata;
using System.Reflection.PortableExecutable;

// Read resources without loading the input assembly or executing its code.
using var file = File.OpenRead(args[0]);
using var pe = new PEReader(file);
var metadata = pe.GetMetadataReader();
var data = pe.GetSectionData(pe.PEHeaders.CorHeader.ResourcesDirectory.RelativeVirtualAddress);
var matched = false;
foreach (var handle in metadata.ManifestResources)
{
    var entry = metadata.GetManifestResource(handle);
    var name = metadata.GetString(entry.Name);
    var reader = data.GetReader(checked((int)entry.Offset), data.Length - checked((int)entry.Offset));
    var bytes = reader.ReadBytes(reader.ReadInt32());
    if (name == "KernelSource")
        matched = File.ReadAllBytes(args[1]).SequenceEqual(bytes);
    if (name.StartsWith("KernelImage_sm", StringComparison.Ordinal))
    {
        int sm = int.Parse(name.Substring("KernelImage_sm".Length));
        File.WriteAllBytes(Path.Combine(args[2], $"sm_{sm}.cubin"), bytes);
    }
}
if (!matched) throw new InvalidDataException("Kernel source changed. Recompile with NVRTC.");
