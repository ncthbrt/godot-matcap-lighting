magick_installed="$(which magick)"
if [[ "$magick_installed"  == '' ]]; then
    echo "imagemagick is not installed"
    exit 1
fi



build_matcaps() {
    args=($*)
    directory="${args[0]}"
    output_file="${args[1]}"
    size="${args[2]}"
    magick montage -background '#000000FF' -define exr:color-type=RGBA -geometry "$size+0+0" "${directory}/{0000,0001,0002,0003,0004,0005,0006,0007,0008}.exr"   "${output_file}_nonmetal.exr"
    magick montage -background '#000000FF' -define exr:color-type=RGBA -geometry "$size+0+0" "${directory}/{0009,0010,0011,0012,0013,0014,0015,0016,0017}.exr"   "${output_file}_metal.exr"
}


build_matcaps "./Blender/MatcapBases" "./godot-matcap-lighting/Matcaps/Textures/reference_matcaps" "1024x512"
build_matcaps "./Blender/FlatmapBases" "./godot-matcap-lighting/Matcaps/Textures/reference_flatmaps" "512x512"
