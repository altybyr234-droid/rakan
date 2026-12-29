#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$ROOT_DIR/my-video"
MEDIA_DIR="$PROJECT_DIR/public/media"
SRC_DIR="$PROJECT_DIR/src"

if [[ ! -f "$PROJECT_DIR/package.json" || ! -d "$SRC_DIR" ]]; then
  echo "لم أجد مشروع Remotion داخل my-video. افتح Codespaces من مستودع rakan ثم أعد المحاولة."
  exit 1
fi

mkdir -p "$MEDIA_DIR"

download_video() {
  local id="$1"
  local name="$2"
  local target="$MEDIA_DIR/$name"

  if [[ -s "$target" ]]; then
    echo "موجود مسبقًا: $name"
    return
  fi

  echo "تنزيل الفيديو: $name"
  curl --fail --location --retry 3 --retry-delay 2 \
    --connect-timeout 25 --max-time 300 \
    --user-agent "Mozilla/5.0" \
    --referer "https://www.pexels.com/" \
    "https://www.pexels.com/download/video/$id/" \
    --output "$target.part"

  mv "$target.part" "$target"
  if [[ "$(file --brief --mime-type "$target")" != "video/mp4" ]]; then
    echo "الملف الذي عاد من Pexels ليس MP4 صالحًا: $name"
    rm -f "$target"
    exit 1
  fi
}

download_image() {
  local url="$1"
  local name="$2"
  local target="$MEDIA_DIR/$name"

  if [[ -s "$target" ]]; then
    echo "موجودة مسبقًا: $name"
    return
  fi

  echo "تنزيل الصورة: $name"
  curl --fail --location --retry 3 --retry-delay 2 \
    --connect-timeout 25 --max-time 180 \
    --user-agent "Mozilla/5.0" \
    "$url" --output "$target.part"

  mv "$target.part" "$target"
  if [[ "$(file --brief --mime-type "$target")" != "image/jpeg" ]]; then
    echo "الملف الذي عاد ليس JPEG صالحًا: $name"
    rm -f "$target"
    exit 1
  fi
}

# فيديوهات Pexels مجانية وفق ترخيص Pexels، للاستخدام المعدّل داخل هذا الفيلم.
download_video "34728592" "makkah-dusk.mp4"
download_video "31535576" "jeddah-corniche-mosque.mp4"

# صور فوتوغرافية حقيقية لرجال ألمع والبلد؛ ستظهر بحركة تقريب/تحريك داخل Remotion.
download_image \
  "https://images.pexels.com/photos/35450189/pexels-photo-35450189/free-photo-of-historic-architecture-in-rijal-almaa-aseer-province.jpeg?auto=compress&dpr=1&h=1600&w=1200" \
  "rijal-almaa.jpg"
download_image \
  "https://images.pexels.com/photos/28506254/pexels-photo-28506254/free-photo-of-historic-architecture-in-al-balad-jeddah.jpeg?auto=compress&dpr=1&h=1600&w=1200" \
  "jeddah-balad-rawashin.jpg"
download_image \
  "https://images.pexels.com/photos/36230499/pexels-photo-36230499/free-photo-of-traditional-architecture-in-jeddah-saudi-arabia.jpeg?auto=compress&dpr=1&h=1600&w=1200" \
  "jeddah-balad-details.jpg"

ABHA_AVAILABLE=false
if [[ -s "$MEDIA_DIR/abha.mp4" ]]; then
  ABHA_AVAILABLE=true
else
  echo "تنبيه: لم أجد abha.mp4 داخل public/media؛ سيبدأ الفيلم بصورة رجال ألمع الحقيقية بدلًا منه."
fi

# احتفظ بنسخة من ملفات القالب قبل التعديل.
if [[ -f "$SRC_DIR/Composition.tsx" && ! -f "$SRC_DIR/Composition.before-masoub.tsx" ]]; then
  cp "$SRC_DIR/Composition.tsx" "$SRC_DIR/Composition.before-masoub.tsx"
fi
if [[ -f "$SRC_DIR/Root.tsx" && ! -f "$SRC_DIR/Root.before-masoub.tsx" ]]; then
  cp "$SRC_DIR/Root.tsx" "$SRC_DIR/Root.before-masoub.tsx"
fi

cat > "$SRC_DIR/Composition.tsx" <<'TSX'
import {
  AbsoluteFill,
  Img,
  OffthreadVideo,
  Sequence,
  Easing,
  interpolate,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";

const ABHA_AVAILABLE = __ABHA_AVAILABLE__;

type ShotProps = {
  name: string;
  media: string;
  kind: "video" | "image";
  kicker: string;
  caption: string;
  emphasis?: boolean;
};

const FilmShot: React.FC<ShotProps> = ({name, media, kind, kicker, caption, emphasis}) => {
  const frame = useCurrentFrame();
  const {durationInFrames} = useVideoConfig();

  const fadeIn = interpolate(frame, [0, 18], [0, 1], {
    easing: Easing.bezier(0.22, 1, 0.36, 1),
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const fadeOut = interpolate(
    frame,
    [durationInFrames - 18, durationInFrames],
    [1, 0],
    {extrapolateLeft: "clamp", extrapolateRight: "clamp"},
  );
  const zoom = interpolate(frame, [0, durationInFrames], [1.035, 1.12], {
    easing: Easing.bezier(0.22, 1, 0.36, 1),
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

  return (
    <AbsoluteFill style={{backgroundColor: "#17130f", opacity: Math.min(fadeIn, fadeOut)}}>
      {kind === "video" ? (
        <OffthreadVideo
          name={name}
          src={staticFile("media/" + media)}
          volume={0}
          style={{width: "100%", height: "100%", objectFit: "cover", scale: zoom}}
        />
      ) : (
        <Img
          name={name}
          src={staticFile("media/" + media)}
          style={{width: "100%", height: "100%", objectFit: "cover", scale: zoom}}
        />
      )}

      <AbsoluteFill
        style={{
          background:
            "linear-gradient(180deg, rgba(12,10,8,0.08) 0%, rgba(12,10,8,0.08) 42%, rgba(12,10,8,0.88) 100%)",
        }}
      />

      <div
        style={{
          position: "absolute",
          top: 108,
          right: 74,
          left: 74,
          display: "flex",
          justifyContent: "flex-end",
        }}
      >
        <div
          dir="rtl"
          lang="ar"
          style={{
            color: "#f1d5a0",
            fontFamily: "Tahoma, Arial, sans-serif",
            fontSize: 30,
            fontWeight: 700,
            textShadow: "0 3px 16px rgba(0,0,0,0.55)",
          }}
        >
          {kicker}
        </div>
      </div>

      <div
        style={{
          position: "absolute",
          right: 72,
          left: 72,
          bottom: emphasis ? 250 : 220,
          textAlign: "right",
        }}
      >
        <div
          dir="rtl"
          lang="ar"
          style={{
            color: "#ffffff",
            fontFamily: "Tahoma, Arial, sans-serif",
            fontSize: emphasis ? 66 : 48,
            fontWeight: 800,
            lineHeight: 1.48,
            textShadow: "0 5px 24px rgba(0,0,0,0.65)",
            maxWidth: 920,
            marginLeft: "auto",
          }}
        >
          {caption}
        </div>
        <div
          style={{
            marginTop: 30,
            marginLeft: "auto",
            width: 112,
            height: 5,
            backgroundColor: "#c7a36b",
            borderRadius: 8,
          }}
        />
      </div>

      <div
        style={{
          position: "absolute",
          bottom: 82,
          right: 72,
          left: 72,
          display: "flex",
          justifyContent: "space-between",
          alignItems: "center",
          color: "rgba(255,255,255,0.76)",
          fontFamily: "Tahoma, Arial, sans-serif",
          fontSize: 20,
        }}
      >
        <span>RAKAN CREATIVE STUDIO</span>
        <span>حكاية المعصوب</span>
      </div>
    </AbsoluteFill>
  );
};

export const MasoubFilm: React.FC = () => {
  return (
    <AbsoluteFill style={{backgroundColor: "#17130f"}}>
      <Sequence name="01 - South opening" from={0} durationInFrames={180}>
        <FilmShot
          name="South Saudi opening"
          media={ABHA_AVAILABLE ? "abha.mp4" : "rijal-almaa.jpg"}
          kind={ABHA_AVAILABLE ? "video" : "image"}
          kicker="جنوب المملكة"
          caption="قد سألت نفسك يوم من الأيام... المعصوب من وين جاء؟"
        />
      </Sequence>

      <Sequence name="02 - Rijal Almaa" from={165} durationInFrames={180}>
        <FilmShot
          name="Rijal Almaa real photograph"
          media="rijal-almaa.jpg"
          kind="image"
          kicker="بين الجبال والقرى"
          caption="خلّنا نبدأ رحلتنا من الجنوب، بين الجبال والقرى وحكايات الأكلات الشعبية."
        />
      </Sequence>

      <Sequence name="03 - Makkah" from={330} durationInFrames={195}>
        <FilmShot
          name="Makkah at dusk"
          media="makkah-dusk.mp4"
          kind="video"
          kicker="حكاية انتقلت مع السنين"
          caption="وبداية المعصوب ما لها تاريخ واحد متفق عليه؛ الروايات تختلف."
        />
      </Sequence>

      <Sequence name="04 - Historic Jeddah" from={510} durationInFrames={180}>
        <FilmShot
          name="Historic Jeddah rawashin"
          media="jeddah-balad-rawashin.jpg"
          kind="image"
          kicker="من جيل إلى جيل"
          caption="لكن طريقة تحضيره انتقلت بين الناس، وكل جيل أضاف لها لمسته."
        />
      </Sequence>

      <Sequence name="05 - Al Balad details" from={675} durationInFrames={180}>
        <FilmShot
          name="Historic Jeddah architecture detail"
          media="jeddah-balad-details.jpg"
          kind="image"
          kicker="الحجاز وجدة"
          caption="ومع الوقت، وصلت الحكاية للحجاز... ثم أخذت مكانها في جدة."
        />
      </Sequence>

      <Sequence name="06 - Jeddah today" from={840} durationInFrames={225}>
        <FilmShot
          name="Jeddah Corniche mosque"
          media="jeddah-corniche-mosque.mp4"
          kind="video"
          kicker="جدة اليوم"
          caption="واليوم، صار المعصوب حاضر على سفرة الفطور، ولكل محل طريقته."
        />
      </Sequence>

      <Sequence name="07 - Closing question" from={1050} durationInFrames={150}>
        <FilmShot
          name="Closing question over real Al Balad image"
          media="jeddah-balad-rawashin.jpg"
          kind="image"
          kicker="ودائمًا فيه سؤال يتكرر..."
          caption="إيش أفضل محل يسوي معصوب في جدة؟"
          emphasis
        />
      </Sequence>
    </AbsoluteFill>
  );
};
TSX

sed -i.bak "s/__ABHA_AVAILABLE__/$ABHA_AVAILABLE/" "$SRC_DIR/Composition.tsx"
rm -f "$SRC_DIR/Composition.tsx.bak"

cat > "$SRC_DIR/Root.tsx" <<'TSX'
import {Composition} from "remotion";
import {MasoubFilm} from "./Composition";

export const RemotionRoot: React.FC = () => {
  return (
    <>
      <Composition
        id="MyComp"
        component={MasoubFilm}
        durationInFrames={1200}
        fps={30}
        width={1080}
        height={1920}
      />
    </>
  );
};
TSX

# احتفظ بالوسائط على الجهاز/داخل Codespace ولا ترفعها إلى المستودع العام.
GITIGNORE="$PROJECT_DIR/.gitignore"
touch "$GITIGNORE"
for pattern in "public/media/*.mp4" "public/media/*.mov" "public/media/*.jpg" "public/media/*.jpeg" "public/media/*.mp3" "public/media/*.wav"; do
  grep -qxF "$pattern" "$GITIGNORE" || printf '%s\n' "$pattern" >> "$GITIGNORE"
done

cat > "$PROJECT_DIR/MEDIA-SOURCES.md" <<'MD'
# Masoub Film — media sources

Downloaded Pexels media is used locally in this Remotion project and is excluded from Git by the project's .gitignore.

- Makkah at Dusk video: https://www.pexels.com/video/panoramic-view-of-makkah-at-dusk-34728592/
- Jeddah Corniche mosque video: https://www.pexels.com/video/beautiful-mosque-by-jeddah-corniche-skyline-31535576/
- Rijal Almaa photograph: https://www.pexels.com/photo/historic-architecture-in-rijal-almaa-aseer-province-35450189/
- Historic Jeddah photograph: https://www.pexels.com/photo/historic-architecture-in-al-balad-jeddah-28506254/
- Historic Jeddah architecture detail: https://www.pexels.com/photo/traditional-architecture-in-jeddah-saudi-arabia-36230499/

Pexels states that its photos and videos can be used for free, including commercial use, and may be modified. Do not redistribute unaltered stock files. See https://www.pexels.com/license/

abha.mp4 is expected to be the user's previously downloaded Saudi Tourism Authority clip. It is used only if it already exists in public/media.

No stock clip of an actual Saudi masoub dish is included. The closing question is therefore shown over real Historic Jeddah footage rather than mislabeling another food as masoub. A real masoub shot or the user's voice recording can be added later.
MD

echo
echo "تم تجهيز مشروع حكاية المعصوب داخل my-video."
echo "الوسائط موجودة في: my-video/public/media"
echo "افتح Remotion Studio وحدّث المعاينة. التعليق الصوتي غير مضاف بعد؛ أرسل تسجيلك عند جاهزيته."
