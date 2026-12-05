#!/bin/bash
set -e

rm -rf designspace/instance_ufos
gftools builder config.yaml

# gftools rebuilds fvar instances and drops their PostScript names.
python3 - <<'PY'
from pathlib import Path

from fontTools.designspaceLib import DesignSpaceDocument
from fontTools.ttLib import TTFont


for stem in ("DraftingMono", "DraftingMono-Italic"):
    designspace = DesignSpaceDocument.fromfile(f"designspace/{stem}.designspace")
    names = {instance.styleName: instance.postScriptFontName
             for instance in designspace.instances}
    sc_stem = stem.replace("DraftingMono", "DraftingMonoSC", 1)
    for path in (Path(f"../fonts/variable/{stem}[wght].ttf"),
                 Path(f"../fonts/variable/{sc_stem}[wght].ttf"),
                 Path(f"../fonts/woff2/{stem}[wght].woff2")):
        with TTFont(path) as font:
            name_table = font["name"]
            for instance in font["fvar"].instances:
                style = name_table.getDebugName(instance.subfamilyNameID)
                postscript_name = names[style]
                if path.name.startswith("DraftingMonoSC"):
                    postscript_name = postscript_name.replace("DraftingMono-", "DraftingMonoSC-", 1)
                instance.postscriptNameID = name_table.addName(postscript_name)
            font.save(path)
PY

for font in ../fonts/ttf/*.ttf ../fonts/otf/*.otf ../fonts/woff2/*.woff2
do
	[[ $font == *"["* ]] && continue
	gftools fix-isfixedpitch --fonts "$font"
	[ -f "$font.fix" ] && mv "$font.fix" "$font"
done
