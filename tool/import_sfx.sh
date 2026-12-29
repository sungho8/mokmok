#!/bin/zsh
# Kenney CC0 효과음(Interface Sounds · Impact Sounds · Casino Audio)을 assets/sfx/*.wav 로 변환한다.
# 사용: tool/import_sfx.sh <세 팩 zip을 푼 폴더>
#   kenney.nl/assets/interface-sounds, impact-sounds, casino-audio (모두 CC0)
# ogg는 iOS에서 재생되지 않아 wav(44.1kHz 모노, 피크 -3dB)로 바꾼다.
set -e
SRC=${1:?zip을 푼 폴더}
OUT=$(dirname $0)/../assets/sfx
mkdir -p $OUT

find_src() { find $SRC -name "$1.ogg" | head -1; }

# conv <원본 이름> <출력 이름> [반음 이동] [볼륨 dB 보정]
conv() {
  local in=$(find_src $1); [ -z "$in" ] && { echo "없음: $1"; exit 1; }
  local semi=${3:-0} gain=${4:-0}
  local rate=$(python3 -c "print(round(44100*2**($semi/12)))")
  local tmp=$OUT/.tmp.wav
  ffmpeg -v error -y -i $in -af "aresample=44100,asetrate=$rate,aresample=44100" -ac 1 $tmp
  local peak=$(ffmpeg -i $tmp -af volumedetect -f null - 2>&1 | sed -n 's/.*max_volume: \(-*[0-9.]*\) dB/\1/p')
  local g=$(python3 -c "print(-3 - ($peak) + ($gain))")
  ffmpeg -v error -y -i $tmp -af "volume=${g}dB" -ac 1 -ar 44100 -c:a pcm_s16le $OUT/$2.wav
  rm $tmp
}

conv click_002 tap 0 -6
conv chip-lay-1 place
conv impactWood_light_002 rival 0 -4
conv chips-collide-1 chip 0 -4
conv chips-stack-3 mult
conv impactBell_heavy_001 big 0 -2
conv impactBell_heavy_001 epic -5
conv impactSoft_heavy_001 minus 0 -2
conv confirmation_002 bonus
conv confirmation_004 goal -2
conv minimize_006 fail
conv cards-pack-open-1 relic 0 -3
conv chips-stack-1 pick 0 -2
conv card-fan-1 reroll 0 -3
conv impactPunch_heavy_001 bomb

# 줄 소리 12단계: 유리 종소리를 펜타토닉으로 올림 (콤보마다 한 음씩)
# -1.48 = 배경음악(D장조, tool/music)과 음을 맞추는 값
steps=(-8.48 -6.48 -4.48 -1.48 0.52 3.52 5.52 7.52 10.52 12.52 15.52 17.52)
for i in {1..12}; do conv glass_001 line_$((i-1)) ${steps[$i]} -2; done

# 별 3개: 화음 (도·미·솔)
conv confirmation_002 star_0 0
conv confirmation_002 star_1 4
conv confirmation_002 star_2 7
# flip·guard·moss·tide·melt·raid·start·boss_in·rankup·unlock·deny 는 tool/music/compose.py 가 만든다.
echo "완료: $(ls $OUT/*.wav | wc -l)개"
