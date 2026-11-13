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
    magick montage -background '#000000FF' -define exr:color-type=RGBA -geometry "$size+0+0" "${directory}/metal_*.exr"   "${output_file}_metal.exr"
    magick montage -background '#000000FF' -define exr:color-type=RGBA -geometry "$size+0+0" "${directory}/nonmetal_*.exr"   "${output_file}_nonmetal.exr"
}


# build_matcaps "./Blender/MatcapBases" "./godot-matcap-lighting/Matcaps/Textures/reference_matcaps" "1024x512"
# build_matcaps "./Blender/FlatmapBases" "./godot-matcap-lighting/Matcaps/Textures/reference_flatmaps" "512x512"
magick montage -background '#000000FF' -define exr:color-type=RGBA -geometry "512x512+0+0" "./Blender/Flatmaps/metal_*.exr"   "./godot-matcap-lighting/Matcaps/Textures/flatmaps.exr"
