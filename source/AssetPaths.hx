package;

// WUHB content is mounted at fs:/vol/content - use romfs:/ only when the
// romfs-wiiu library is available (-D romfs).
@:build(g2x.G2Assets.buildFileReferences("assets/romfs/assets/", true,
	#if romfs "romfs:/assets/" #else "fs:/vol/content/assets/" #end))
class AssetPaths {}
