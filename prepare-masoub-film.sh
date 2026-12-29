#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$ROOT_DIR/my-video"
MEDIA_DIR="$PROJECT_DIR/public/media"
SRC_DIR="$PROJECT_DIR/src"

if [[ ! -f "$PROJECT_DIR/package.json" || ! -d "$SRC_DIR" ]]; then
  echo "لم أجد مشروع Remotion داخل my-video."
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
  local mime
  mime="$(file --brief --mime-type "$target")"
  if [[ "$mime" != "video/mp4" && "$mime" != "application/octet-stream" && "$mime" != video/* ]]; then
    echo "الملف الذي عاد ليس فيديو MP4 صالحًا (نوع الملف: $mime): $name"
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

echo "== تنزيل اللقطات الحقيقية =="
download_video "34728592" "makkah-dusk.mp4"
download_video "35593652" "jeddah-aerial.mp4"
download_video "34747274" "jeddah-waterfront.mp4"

download_image "https://images.pexels.com/photos/35450193/pexels-photo-35450193.jpeg?cs=srgb&dl=pexels-mustafa-ahmed-1077802985-35450193.jpg&fm=jpg" "aseer-mountain.jpg"
download_image "https://images.pexels.com/photos/35450189/pexels-photo-35450189.jpeg?cs=srgb&dl=pexels-mustafa-ahmed-1077802985-35450189.jpg&fm=jpg" "rijal-almaa.jpg"
download_image "https://images.pexels.com/photos/28506254/pexels-photo-28506254.jpeg?cs=srgb&dl=pexels-abdullah-alallah-314142096-28506254.jpg&fm=jpg" "jeddah-balad-rawashin.jpg"
download_image "https://images.pexels.com/photos/36230499/pexels-photo-36230499.jpeg?cs=srgb&dl=pexels-moph-36230499.jpg&fm=jpg" "jeddah-balad-details.jpg"
download_image "https://images.pexels.com/photos/35890930/pexels-photo-35890930.jpeg?cs=srgb&dl=pexels-miguel-cuenca-67882473-35890930.jpg&fm=jpg" "jeddah-balad-street.jpg"
download_image "https://upload.wikimedia.org/wikipedia/commons/e/e7/%D9%85%D8%B1%D8%B3%D9%87.JPG" "marsa-jazan.jpg"

ABHA_AVAILABLE=false
if [[ -s "$MEDIA_DIR/abha.mp4" ]]; then
  ABHA_AVAILABLE=true
  echo "سيُستخدم المقطع المحلي abha.mp4 في الافتتاح."
else
  echo "لم أجد abha.mp4؛ سيُستخدم تصوير جبال عسير الثابت بحركة سينمائية."
fi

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
} from "remotion";

const ABHA_AVAILABLE = __ABHA_AVAILABLE__;

type FilmShotProps = {
  name: string;
  media: string;
  kind: "video" | "image";
  kicker: string;
  caption: string;
  emphasis?: boolean;
  credit?: string;
  durationInFrames: number;
};

const FilmShot: React.FC<FilmShotProps> = ({
  name,
  media,
  kind,
  kicker,
  caption,
  emphasis,
  credit,
  durationInFrames,
}) => {
  const frame = useCurrentFrame();
  const fadeIn = interpolate(frame, [0, 15], [0, 1], {
    easing: Easing.bezier(0.22, 1, 0.36, 1),
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const fadeOut = interpolate(
    frame,
    [durationInFrames - 15, durationInFrames],
    [1, 0],
    {extrapolateLeft: "clamp", extrapolateRight: "clamp"},
  );
  const zoom = interpolate(frame, [0, durationInFrames], [1.04, 1.12], {
    easing: Easing.bezier(0.22, 1, 0.36, 1),
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });
  const pan = interpolate(frame, [0, durationInFrames], [14, -14], {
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
          style={{
            width: "100%",
            height: "100%",
            objectFit: "cover",
            scale: zoom,
            translate: pan + "px 0px",
          }}
        />
      )}
      <AbsoluteFill
        style={{
          background:
            "linear-gradient(180deg, rgba(12,10,8,0.10) 0%, rgba(12,10,8,0.05) 35%, rgba(12,10,8,0.86) 100%)",
        }}
      />
      <div
        style={{
          position: "absolute",
          top: 112,
          right: 76,
          left: 76,
          display: "flex",
          justifyContent: "flex-end",
        }}
      >
        <div
          dir="rtl"
          lang="ar"
          style={{
            color: "#e6c28e",
            fontFamily: "Tahoma, Arial, sans-serif",
            fontSize: 30,
            fontWeight: 700,
            textShadow: "0 3px 18px rgba(0,0,0,0.62)",
          }}
        >
          {kicker}
        </div>
      </div>
      <div
        style={{
          position: "absolute",
          right: 76,
          left: 76,
          bottom: emphasis ? 270 : 236,
          textAlign: "right",
        }}
      >
        <div
          dir="rtl"
          lang="ar"
          style={{
            color: "#ffffff",
            fontFamily: "Tahoma, Arial, sans-serif",
            fontSize: emphasis ? 68 : 51,
            fontWeight: 800,
            lineHeight: 1.48,
            textShadow: "0 5px 26px rgba(0,0,0,0.72)",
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
            width: 116,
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
          right: 76,
          left: 76,
          display: "flex",
          justifyContent: "space-between",
          alignItems: "center",
          color: "rgba(255,255,255,0.8)",
          fontFamily: "Tahoma, Arial, sans-serif",
          fontSize: 20,
        }}
      >
        <span>RAKAN CREATIVE STUDIO</span>
        <span>حكاية المعصوب</span>
      </div>
      {credit ? (
        <div
          dir="ltr"
          style={{
            position: "absolute",
            left: 76,
            right: 76,
            bottom: 35,
            color: "rgba(255,255,255,0.82)",
            fontFamily: "Arial, sans-serif",
            fontSize: 15,
            textAlign: "left",
          }}
        >
          {credit}
        </div>
      ) : null}
    </AbsoluteFill>
  );
};

export const MasoubFilm: React.FC = () => (
  <AbsoluteFill style={{backgroundColor: "#17130f"}}>
    <Sequence name="01 - Southern Saudi opening" from={0} durationInFrames={150}>
      <FilmShot
        name="Southern Saudi mountains"
        durationInFrames={150}
        media={ABHA_AVAILABLE ? "abha.mp4" : "aseer-mountain.jpg"}
        kind={ABHA_AVAILABLE ? "video" : "image"}
        kicker="جنوب المملكة"
        caption="قد سألت نفسك يوم من الأيام... المعصوب من وين جاء؟"
      />
    </Sequence>
    <Sequence name="02 - Rijal Almaa" from={135} durationInFrames={150}>
      <FilmShot
        name="Rijal Almaa real photograph"
        durationInFrames={150}
        media="rijal-almaa.jpg"
        kind="image"
        kicker="بداية الرحلة"
        caption="خلّنا نرجع شوي لزمان، ونبدأ رحلتنا من جنوب المملكة."
      />
    </Sequence>
    <Sequence name="03 - Makkah at dusk" from={270} durationInFrames={180}>
      <FilmShot
        name="Makkah at dusk"
        durationInFrames={180}
        media="makkah-dusk.mp4"
        kind="video"
        kicker="حكايات من زمان"
        caption="في جازان، فيه أكلة شعبية قريبة منه يسمّونها المرسة."
      />
    </Sequence>
    <Sequence name="04 - Recipes passed through generations" from={435} durationInFrames={180}>
      <FilmShot
        name="Historic Jeddah architecture"
        durationInFrames={180}
        media="jeddah-balad-rawashin.jpg"
        kind="image"
        kicker="من جيل إلى جيل"
        caption="لكن بدايته بالضبط عليها أكثر من رواية."
      />
    </Sequence>
    <Sequence name="05 - Historic Jeddah streets" from={600} durationInFrames={180}>
      <FilmShot
        name="Historic Al-Balad street"
        durationInFrames={180}
        media="jeddah-balad-street.jpg"
        kind="image"
        kicker="الحجاز وجدة"
        caption="ومع مرور السنين، انتقلت طرق التحضير بين المناطق، وكل جيل أضاف لمسته."
      />
    </Sequence>
    <Sequence name="06 - Jeddah aerial" from={765} durationInFrames={90}>
      <FilmShot
        name="Jeddah aerial cityscape"
        media="jeddah-aerial.mp4"
        kind="video"
        durationInFrames={90}
        kicker="جدة اليوم"
        caption="ومع الوقت، صار المعصوب معروف في مكة والحجاز، ووصلت حكايته لجدة."
      />
    </Sequence>
    <Sequence name="07 - Jeddah waterfront" from={840} durationInFrames={105}>
      <FilmShot
        name="Jeddah Corniche waterfront"
        media="jeddah-waterfront.mp4"
        kind="video"
        durationInFrames={105}
        kicker="من الماضي للحاضر"
        caption="وصار حاضر على سفرة الفطور، ولكل محل طريقته."
      />
    </Sequence>
    <Sequence name="08 - Real Masoub dish" from={930} durationInFrames={135}>
      <FilmShot
        name="Real Masoub dish photograph"
        media="masoub-plate.jpg"
        kind="image"
        durationInFrames={135}
        kicker="مكونات بسيطة"
        caption="خبز وموز وسمن وعسل... نكهة يعرفها أهل جدة."
        credit="Food photo: SharabSalam / Wikimedia Commons / CC BY-SA 4.0"
      />
    </Sequence>
    <Sequence name="09 - Closing question" from={1050} durationInFrames={150}>
      <FilmShot
        name="Closing question over real Masoub photograph"
        media="masoub-plate.jpg"
        kind="image"
        durationInFrames={150}
        kicker="ودائمًا فيه سؤال يتكرر..."
        caption="إيش أفضل محل يسوي معصوب في جدة؟"
        emphasis
        credit="Food photo: SharabSalam / Wikimedia Commons / CC BY-SA 4.0"
      />
    </Sequence>
  </AbsoluteFill>
);
TSX

sed -i.bak "s/__ABHA_AVAILABLE__/$ABHA_AVAILABLE/" "$SRC_DIR/Composition.tsx"
rm -f "$SRC_DIR/Composition.tsx.bak"

cat > "$SRC_DIR/Root.tsx" <<'TSX'
import {Composition} from "remotion";
import {MasoubFilm} from "./Composition";

export const RemotionRoot: React.FC = () => (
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
TSX

cat > "$PROJECT_DIR/VOICEOVER-MASOUB.txt" <<'TXT'
النص المقترح للتعليق الصوتي — حوالي 40 ثانية

قد سألت نفسك يوم من الأيام... المعصوب من وين جاء؟

خلّنا نرجع شوي لزمان، ونبدأ رحلتنا من جنوب المملكة.
في جازان فيه أكلة شعبية قديمة اسمها المرسة، قريبة من المعصوب؛ خبز ينهرس مع الموز، وينضاف له السمن والعسل.

والمعصوب من الأكلات التقليدية المعروفة في مدن مكة وجازان، ومع مرور السنين تنوّعت طرق تحضيره، وكل مكان صار له لمسته.

لين صار حاضر على سفرة الفطور في جدة.

ودائمًا فيه سؤال يتكرر...
إيش أفضل محل يسوي معصوب في جدة؟

ملاحظة تاريخية: البداية من الجنوب اختيار بصري وسردي، وليست تأكيدًا أن المعصوب نشأ هناك. موسوعة المملكة تذكر المعصوب ضمن الأكلات التقليدية في مدن مكة وجازان، وتصف المرسة كوجبة جازانية قريبة منه.
TXT

cat > "$PROJECT_DIR/MEDIA-SOURCES.md" <<'MD'
# Masoub Film — media sources and licenses

## Pexels media
Pexels states that its photos and videos can be used free for personal and commercial projects, may be modified, and do not require attribution. Check the current license before publication: https://www.pexels.com/license/

- Makkah at dusk video (34728592): https://www.pexels.com/video/panoramic-view-of-makkah-at-dusk-34728592/
- Jeddah aerial cityscape video (35593652): https://www.pexels.com/video/aerial-view-of-jeddah-cityscape-in-saudi-arabia-35593652/
- Jeddah Corniche waterfront video (34747274): https://www.pexels.com/video/scenic-view-of-jeddah-corniche-sea-and-skyline-34747274/
- Aseer mountain photograph (35450193): https://www.pexels.com/photo/scenic-mountain-views-in-aseer-province-35450193/
- Rijal Almaa photograph (35450189): https://www.pexels.com/photo/historic-architecture-in-rijal-almaa-aseer-province-35450189/
- Historic Jeddah photograph (28506254): https://www.pexels.com/photo/historic-architecture-in-al-balad-jeddah-28506254/
- Historic Jeddah detail photograph (36230499): https://www.pexels.com/photo/traditional-architecture-in-jeddah-saudi-arabia-36230499/
- Historic Jeddah street photograph (35890930): https://www.pexels.com/photo/traditional-street-in-al-balad-jeddah-35890930/

## Real Jazan Mersah photograph — separate license
- File: مرسه.JPG
- Description: Jazan mersah, a traditional Southern Saudi dish closely related to masoub.
- Author: MrJoker07
- Source: https://commons.wikimedia.org/wiki/File:مرسه.JPG
- Direct file: https://upload.wikimedia.org/wikipedia/commons/e/e7/مرسه.JPG
- License: Creative Commons Attribution-ShareAlike 3.0 Unported (CC BY-SA 3.0)
- Required credit shown in the film: Photo: MrJoker07 / Wikimedia Commons / CC BY-SA 3.0
- License link: https://creativecommons.org/licenses/by-sa/3.0/
- This is a photograph of Jazan mersah, not a claim that it is identical to every regional version of masoub.

## Historical context used for narration
- Saudi regional food coverage identifies masoub as a well-known dish in the Makkah Region: https://albiladdaily.com/2021/12/22/%D9%87%D9%88%D8%A7%D8%A9-%D8%A7%D9%84%D8%B7%D9%87%D9%8A-%D9%8A%D8%A8%D9%87%D8%B1%D9%88%D9%86-%D8%B2%D9%88%D8%A7%D8%B1-%D9%85%D9%87%D8%B1%D8%AC%D8%A7%D9%86-%D8%A7%D9%84%D8%A8%D8%AD%D8%B1-%D8%A7%D9%84/
- A contemporary food explainer notes that masoub's exact origin is disputed and that Jazan has a closely related dish called al-marsa: https://comesaudi.org/ar/taam/ma-huwa-al-masoub/

## User-provided footage
If abha.mp4 already exists in public/media, the opening uses it. Confirm that you have permission to reuse that file in your public video. Otherwise the film falls back to the Aseer mountain photograph.
MD

GITIGNORE="$PROJECT_DIR/.gitignore"
touch "$GITIGNORE"
for pattern in "public/media/*.mp4" "public/media/*.mov" "public/media/*.jpg" "public/media/*.jpeg" "public/media/*.mp3" "public/media/*.wav" "out/*.mp4"; do
  grep -qxF "$pattern" "$GITIGNORE" || printf '%s\n' "$pattern" >> "$GITIGNORE"
done

echo
echo "اكتمل تجهيز مشروع حكاية المعصوب داخل my-video."
echo "المقاطع والصور في: my-video/public/media"
echo "الفيديو عمودي 1080x1920 ومدته 40 ثانية."
echo "النص الصوتي محفوظ في my-video/VOICEOVER-MASOUB.txt"
echo "لا يوجد تعليق صوتي مسجل بعد؛ أضف تسجيلك لاحقًا لمزامنته مع المشاهد."
echo
echo "== تصدير الفيديو النهائي =="
mkdir -p "$PROJECT_DIR/out"
(cd "$PROJECT_DIR" && npx remotion render MyComp out/masoub-film.mp4 --concurrency=2)
echo
echo "تم إنشاء الفيديو: my-video/out/masoub-film.mp4"
