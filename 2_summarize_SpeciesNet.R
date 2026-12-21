# =====================================================================
#  SpeciesNet 結果の集計スクリプト（クマ・シーケンス単位）
#
#  1_run_SpeciesNet.bat で作った結果ファイル（.json）を読み込み、
#  「シーケンス（カメラが1回反応したときに続けて撮った写真のまとまり）」
#  ごとに、クマが写っているかどうかをまとめて表（CSV）にします。
#
#  ・同じカメラで、撮影時刻の間隔が sequence_gap_sec 秒以内の写真を
#    1つのシーケンスとみなします。
#  ・SpeciesNet の結果には撮影時刻が入っていないため、写真ファイルに
#    埋め込まれた撮影日時（Exif の DateTimeOriginal。カメラのメーカーによらない
#    共通の規格）を読み取ります。写真に焼き込まれた日付の帯は使いません。
#    そのため、このスクリプトを実行するパソコンから写真が見える必要があります。
#  ・撮影日時が読めない写真は「時刻不明」とし、1枚ずつ別のシーケンスとします。
#    （ファイルの更新日時は、コピーやダウンロードで変わるため使いません）
#  ・R 4.2 以上で動かしてください。
#  ・シーケンスの判定は、「空（blank）」「判定不能」以外の写真のうち、
#    いちばん自信の度合い（score）が高い写真の判定とします。
#    （該当がなければ、すべての写真のうち最も score が高い判定）
#
#  使い方は「マニュアル.pdf」を見てください。
#  変更が必要なのは、下の「設定」の部分だけです。
# =====================================================================


# ===== 設定（ここだけ書き換えてください） =============================
# パスの区切りは「/」で書いてください（例: "D:/camera/results"）。
# 「\」を使う場合は「\\」と2つ重ねてください。

# 1_run_SpeciesNet.bat の SAVEDIR に指定したフォルダ
speciesnet_dir <- "D:/camera/results"

# 集計結果を保存するフォルダ（なければ自動で作ります）
output_dir <- "D:/camera/summary"

# 読み込む結果ファイル名の末尾（.bat の SUFFIX と同じにする）
json_suffix <- "_Sp2"

# 同じシーケンスとみなす撮影間隔（秒）
sequence_gap_sec <- 60

# (写真を動かした場合のみ) ① で判定したときの写真フォルダと、いまの写真フォルダ
#   例: USBドライブの文字が D: から E: に変わった場合
#       photo_dir_old <- "D:/camera/images"
#       photo_dir_new <- "E:/camera/images"
#   写真を動かしていなければ "" のままにしてください。
photo_dir_old <- ""
photo_dir_new <- ""

# (任意) カメラの設置期間の表（CSV）。撮影頻度（RAI）の計算に使います。
#   列: group, camera, start_date（設置日）, end_date（回収日）
#       exclude（問題があったカメラに 1 を書くと、地域全体の集計から除く。空欄なら使う）
#       note（メモ。除外の理由など。自由に書いてよい）
#   exclude と note の列はなくても動きます。
#   "" のままなら、各カメラの最初と最後の写真の日付から調査日数を計算します。
#   "" のまま実行すると output_dir に「3_effort_template.csv」（ひな形）ができるので、
#   別名で保存し、日付を直して使うと便利です。
#   例: effort_file <- "D:/camera/effort.csv"
effort_file <- ""
# =====================================================================


# クマの判定：AIの判定の「科」がクマ科（ursidae）なら、すべてクマとする。
#   科まで（bear family）・属まで（ursus species）・種まで（asiatic black bear など）
#   のどの細かさの判定でも、クマ科ならクマになる。
#   目（carnivora）より大まかな判定（carnivorous mammal, mammal, animal）はクマとしない。
bear_family <- "ursidae"


# ---- 準備 -----------------------------------------------------------
needed <- c("jsonlite", "dplyr", "readr")
missing_pkg <- needed[!vapply(needed, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing_pkg) > 0) {
  stop("次のパッケージが入っていません。下の1行を実行してから、もう一度実行してください。\n",
       "  install.packages(c(", paste0('"', missing_pkg, '"', collapse = ", "), "))",
       call. = FALSE)
}
suppressPackageStartupMessages({
  library(jsonlite)
  library(dplyr)
  library(readr)
})

if (!dir.exists(speciesnet_dir)) {
  stop("speciesnet_dir のフォルダが見つかりません: ", speciesnet_dir, call. = FALSE)
}
dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)
out <- function(name) file.path(output_dir, name)


# ---- SpeciesNet の結果を読み込む --------------------------------------
message("\n[1/3] SpeciesNet の結果を読み込んでいます...")

json_files <- list.files(speciesnet_dir,
                         pattern = paste0(json_suffix, "\\.json$"),
                         recursive = TRUE, full.names = TRUE)
if (length(json_files) == 0) {
  stop("結果ファイル（*", json_suffix, ".json）が見つかりません。\n",
       "speciesnet_dir と json_suffix の設定を確認してください。", call. = FALSE)
}

pick <- function(lst, key, type) {
  vapply(lst, function(p) {
    v <- p[[key]]
    if (is.null(v) || length(v) == 0) as(NA, type) else as(v[[1]], type)
  }, FUN.VALUE = as(NA, type))
}

read_one_json <- function(path) {
  preds <- jsonlite::read_json(path)$predictions
  if (length(preds) == 0) return(NULL)
  failed <- vapply(preds, function(p) length(p[["failures"]]) > 0, logical(1))
  tibble(
    group      = basename(dirname(path)),
    camera     = sub(paste0(json_suffix, "\\.json$"), "", basename(path)),
    filepath   = gsub("\\\\", "/", pick(preds, "filepath", "character")),
    prediction = ifelse(failed, NA_character_, pick(preds, "prediction", "character")),
    score      = ifelse(failed, NA_real_, pick(preds, "prediction_score", "numeric"))
  )
}

sp <- bind_rows(lapply(json_files, read_one_json)) %>%
  mutate(
    # 予測は「ID;綱;目;科;属;種;英語名」の形。4番目の「科」を取り出す
    family         = vapply(strsplit(ifelse(is.na(prediction), "", prediction), ";", fixed = TRUE),
                            function(x) if (length(x) >= 4) tolower(trimws(x[4])) else "",
                            character(1)),
    predicted_name = ifelse(is.na(prediction), "failure", sub(".*;", "", prediction)),
    is_bear        = family == bear_family,
    # 「空」「判定不能」「失敗」以外の判定かどうか
    useful         = !is.na(score) & !grepl("blank|no cv result", predicted_name)
  ) %>%
  select(-prediction, -family)

message("  読み込んだファイル: ", length(json_files), " 個 / 写真: ", nrow(sp), " 枚")


# ---- 撮影時刻を読み取る ----------------------------------------------
message("\n[2/3] 写真の撮影時刻を読み取っています（写真が多いと時間がかかります）...")

time_format <- "^[0-9]{4}:[0-9]{2}:[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$"

# 写真（JPEG）の Exif から撮影日時を読む。
# 優先順: DateTimeOriginal（撮影日時）> DateTimeDigitized > DateTime
# 戻り値: c(日時の文字列, 読み取り結果)
read_shot_time <- function(path) {
  b <- tryCatch(readBin(path, "raw", 131072), error = function(e) NULL,
                warning = function(w) NULL)
  if (is.null(b) || length(b) < 4) return(c(NA_character_, "photo_not_found"))
  if (b[1] != as.raw(0xFF) || b[2] != as.raw(0xD8)) return(c(NA_character_, "not_jpeg"))
  n <- length(b)
  u16 <- function(k) as.integer(b[k]) * 256L + as.integer(b[k + 1L])
  i <- 3L
  while (i + 3L <= n && b[i] == as.raw(0xFF)) {
    marker <- as.integer(b[i + 1L])
    if (marker %in% c(0xD9, 0xDA)) break           # 画像データの始まり（Exif なし）
    len <- u16(i + 2L)
    seg <- i + 4L
    if (marker == 0xE1 && seg + 5L <= n &&
        identical(b[seg:(seg + 5L)], as.raw(c(0x45, 0x78, 0x69, 0x66, 0, 0)))) {
      t0 <- seg + 6L                                # TIFF ヘッダーの位置
      le <- identical(b[t0:(t0 + 1L)], as.raw(c(0x49, 0x49)))
      rd <- function(off, size) {
        k <- t0 + off
        if (is.na(k) || k < 1 || k + size - 1L > n) return(NA_real_)
        v <- as.numeric(b[k:(k + size - 1L)])
        if (le) v <- rev(v)
        sum(v * 256^((size - 1):0))
      }
      read_ifd <- function(off) {
        cnt <- rd(off, 2)
        if (is.na(cnt) || cnt > 1000) return(list())
        res <- list()
        for (e in seq_len(cnt) - 1) {
          eo  <- off + 2 + e * 12
          tag <- rd(eo, 2)
          if (is.na(tag)) break
          res[[as.character(tag)]] <- rd(eo + 8, 4)  # 値の置き場所
        }
        res
      }
      get_time <- function(ptr) {
        if (is.null(ptr) || is.na(ptr)) return(NA_character_)
        k <- t0 + ptr
        if (k + 18L > n) return(NA_character_)
        bb <- b[k:(k + 18L)]
        if (any(bb == as.raw(0))) return(NA_character_)
        s <- rawToChar(bb)
        if (grepl(time_format, s)) s else NA_character_
      }
      ifd0 <- read_ifd(rd(4, 4))
      exif <- if (!is.null(ifd0[["34665"]])) read_ifd(ifd0[["34665"]]) else list()
      cand <- c(get_time(exif[["36867"]]), get_time(exif[["36868"]]), get_time(ifd0[["306"]]))
      cand <- cand[!is.na(cand)]
      if (length(cand) > 0) return(c(cand[1], "ok"))
      return(c(NA_character_, "no_time_in_photo"))
    }
    i <- seg + len - 2L
  }
  c(NA_character_, "no_time_in_photo")
}

# 写真を動かした場合は、写真の場所を読み替える
photo_path <- sp$filepath
if (photo_dir_old != "" && photo_dir_new != "") {
  old <- sub("/$", "", gsub("\\\\", "/", photo_dir_old))
  new <- sub("/$", "", gsub("\\\\", "/", photo_dir_new))
  hit <- startsWith(tolower(photo_path), tolower(old))
  photo_path[hit] <- paste0(new, substring(photo_path[hit], nchar(old) + 1))
  sp$filepath <- photo_path        # 表には、いまの写真の場所を書く
}

# 前回読み取った撮影時刻の控え（photo_times_cache.csv）があれば再利用する。
# 写真の場所・大きさ・更新日時が前回と同じ写真だけ使い、違う写真は読み直す。
# 控えを消しても、全部の写真を読み直すだけで結果は変わらない。
cache_path <- out("photo_times_cache.csv")
info    <- file.info(photo_path, extra_cols = FALSE)
p_size  <- info$size
p_mtime <- floor(as.numeric(info$mtime))
shot_time   <- rep(NA_character_, length(photo_path))
shot_status <- rep(NA_character_, length(photo_path))

if (file.exists(cache_path)) {
  cache <- tryCatch(read.csv(cache_path, colClasses = "character", fileEncoding = "UTF-8",
                             na.strings = c("", "NA")),
                    error = function(e) NULL, warning = function(w) NULL)
  if (!is.null(cache) &&
      all(c("filepath", "size", "mtime", "datetime", "time_status") %in% names(cache))) {
    k   <- match(photo_path, cache$filepath)
    hit <- !is.na(k) & !is.na(p_size) &
      (as.numeric(cache$size[k]) == p_size) & (as.numeric(cache$mtime[k]) == p_mtime)
    hit <- hit %in% TRUE
    shot_time[hit]   <- cache$datetime[k[hit]]
    shot_status[hit] <- cache$time_status[k[hit]]
  }
}

todo <- is.na(shot_status)
if (sum(!todo) > 0) {
  message("  前回読み取った撮影時刻を使います: ", sum(!todo), " 枚 / 新たに読み取る写真: ",
          sum(todo), " 枚")
}
if (any(todo)) {
  r <- vapply(photo_path[todo], read_shot_time, character(2), USE.NAMES = FALSE)
  shot_time[todo]   <- r[1, ]
  shot_status[todo] <- r[2, ]
}

# 控えを保存（見つからなかった写真は次回また探すので保存しない）
keep <- !is.na(p_size) & shot_status != "photo_not_found" & !duplicated(photo_path)
tryCatch(
  write.csv(data.frame(filepath = photo_path[keep], size = p_size[keep], mtime = p_mtime[keep],
                       datetime = shot_time[keep], time_status = shot_status[keep]),
            cache_path, row.names = FALSE, fileEncoding = "UTF-8", na = ""),
  error = function(e) message("  [注意] 撮影時刻の控えを保存できませんでした（結果には影響しません）。")
)

sp$datetime    <- as.POSIXct(shot_time, format = "%Y:%m:%d %H:%M:%S", tz = "UTC")
sp$time_status <- shot_status

n_notfound <- sum(sp$time_status == "photo_not_found")
if (n_notfound == nrow(sp)) {
  stop("写真が1枚も見つからず、撮影時刻を読み取れませんでした。\n",
       "このパソコンから、結果ファイルに記録された写真の場所が見えるか確認してください。\n",
       "写真を別の場所に動かした場合は、photo_dir_old と photo_dir_new を設定してください。\n",
       "  探した写真の例: ", photo_path[1], call. = FALSE)
}
if (n_notfound > 0) {
  message("  [注意] 見つからない写真が ", n_notfound, " 枚あります。")
}
n_notime <- sum(sp$time_status %in% c("not_jpeg", "no_time_in_photo"))
if (n_notime > 0) {
  message("  [注意] 撮影日時が記録されていない写真が ", n_notime, " 枚あります。")
}
if (n_notfound + n_notime > 0) {
  message("         これらは時刻不明として、1枚ずつ別のシーケンスとして扱います。")
}


# ---- シーケンスに分けて集計する ---------------------------------------
message("\n[3/3] シーケンスごとにまとめています...")

sp <- sp %>%
  arrange(group, camera, datetime, filepath) %>%
  group_by(group, camera) %>%
  mutate(
    gap     = as.numeric(difftime(datetime, lag(datetime), units = "secs")),
    new_seq = is.na(gap) | gap > sequence_gap_sec,
    seq_no  = cumsum(new_seq)
  ) %>%
  ungroup() %>%
  mutate(sequence_id = sprintf("%s_%s_%05d", group, camera, seq_no))

# シーケンスの代表となる写真（判定に使う写真）を選ぶ
best <- sp %>%
  group_by(sequence_id) %>%
  mutate(cand = if (any(useful)) useful else !is.na(score)) %>%
  filter(cand) %>%
  arrange(desc(score), .by_group = TRUE) %>%
  slice(1) %>%
  ungroup() %>%
  select(sequence_id, best_name = predicted_name, best_score = score,
         bear = is_bear, best_filepath = filepath)

sequences <- sp %>%
  group_by(group, camera, sequence_id) %>%
  summarise(
    start_time    = min(datetime),
    end_time      = max(datetime),
    n_images      = n(),
    n_bear_images = sum(is_bear),
    n_images_no_time = sum(is.na(datetime)),
    .groups = "drop"
  ) %>%
  left_join(best, by = "sequence_id") %>%
  mutate(
    best_name  = ifelse(is.na(best_name), "failure", best_name),
    bear       = bear %in% TRUE,
    start_time = format(start_time, "%Y-%m-%d %H:%M:%S"),
    end_time   = format(end_time, "%Y-%m-%d %H:%M:%S")
  ) %>%
  select(group, camera, sequence_id, start_time, end_time, n_images,
         bear, best_name, best_score, n_bear_images, n_images_no_time, best_filepath)

write_excel_csv(sequences, out("2_per_sequence.csv"))

# カメラごとのまとめ
camera_summary <- sequences %>%
  group_by(group, camera) %>%
  summarise(
    first_time       = if (all(is.na(start_time))) NA_character_ else min(start_time, na.rm = TRUE),
    last_time        = if (all(is.na(end_time))) NA_character_ else max(end_time, na.rm = TRUE),
    n_images         = sum(n_images),
    n_images_no_time = sum(n_images_no_time),
    n_sequences      = n(),
    n_bear_sequences = sum(bear),
    max_bear_score   = if (any(bear)) max(best_score[bear]) else NA_real_,
    .groups = "drop"
  )

message("  シーケンス: ", nrow(sequences), " 個 / クマと判定されたシーケンス: ",
        sum(sequences$bear), " 個")


# ---- 調査日数（撮影努力量）と撮影頻度（RAI） ----------------------------
# 日付の文字を Date にする（"2025-08-27", "2025/8/27", 時刻つきも可）
parse_day <- function(x) {
  x <- gsub("/", "-", trimws(sub("[ T].*$", "", trimws(x))))
  as.Date(x, format = "%Y-%m-%d")
}

# CSV を読む（UTF-8 でも、Excel で普通に保存した Shift-JIS でも読めるようにする）
read_csv_any <- function(path) {
  txt <- rawToChar(readBin(path, "raw", file.size(path)))
  if (!validUTF8(txt)) txt <- iconv(txt, from = "CP932", to = "UTF-8")
  txt <- sub("^﻿", "", txt)
  df <- read.csv(text = txt, colClasses = "character", check.names = FALSE,
                 strip.white = TRUE, na.strings = c("", "NA"))
  names(df) <- tolower(trimws(names(df)))
  df
}

# exclude 列の値を TRUE/FALSE にする（読めない値は NA）
parse_exclude <- function(x) {
  v <- tolower(trimws(ifelse(is.na(x), "", x)))
  v <- chartr("０１", "01", v)
  yes <- c("1", "true", "t", "yes", "y", "x", "○", "〇", "◯", "除外")  # ○ 〇 ◯ 除外
  no  <- c("", "0", "false", "f", "no", "n")
  ifelse(v %in% yes, TRUE, ifelse(v %in% no, FALSE, NA))
}

# 写真から推定した期間（最初と最後の写真の日付）
photo_period <- camera_summary %>%
  transmute(group, camera,
            start_date = format(parse_day(first_time)),
            end_date   = format(parse_day(last_time)))

if (effort_file == "") {
  # ひな形を保存（effort_file を指定したときは作らない）
  # last_time（最後の写真の日時）は回収日を直すときの参考。読み込むときは使わない。
  template <- photo_period %>%
    left_join(camera_summary %>% select(group, camera, last_time), by = c("group", "camera")) %>%
    mutate(exclude = "", note = "") %>%
    select(group, camera, start_date, end_date, last_time, exclude, note)
  write_excel_csv(template, out("3_effort_template.csv"), na = "")
  message("  設置期間の表のひな形を作りました: 3_effort_template.csv")
  effort <- photo_period %>% mutate(effort_source = "photos", exclude = FALSE, note = NA_character_)
} else {
  if (!file.exists(effort_file)) stop("effort_file が見つかりません: ", effort_file, call. = FALSE)
  effort_in <- read_csv_any(effort_file)
  need <- c("group", "camera", "start_date", "end_date")
  if (!all(need %in% names(effort_in))) {
    stop("effort_file に必要な列がありません: ",
         paste(setdiff(need, names(effort_in)), collapse = ", "),
         "\n列名は group, camera, start_date, end_date にしてください。", call. = FALSE)
  }
  if (!"exclude" %in% names(effort_in)) effort_in$exclude <- NA_character_
  if (!"note" %in% names(effort_in))    effort_in$note    <- NA_character_
  effort_in <- effort_in[, c(need, "exclude", "note")] %>% filter(!is.na(group) | !is.na(camera))
  bad <- is.na(parse_day(effort_in$start_date)) | is.na(parse_day(effort_in$end_date))
  if (any(bad)) {
    stop("effort_file の日付が読めない行があります（2025-08-27 のように書いてください）:\n",
         paste0("  ", effort_in$group[bad], " / ", effort_in$camera[bad], collapse = "\n"),
         call. = FALSE)
  }
  ex <- parse_exclude(effort_in$exclude)
  if (any(is.na(ex))) {
    stop("effort_file の exclude 列に読めない値があります（除くカメラは 1、使うカメラは空欄にしてください）:\n",
         paste0("  ", effort_in$group[is.na(ex)], " / ", effort_in$camera[is.na(ex)],
                "：", effort_in$exclude[is.na(ex)], collapse = "\n"),
         call. = FALSE)
  }
  effort_in$exclude <- ex
  no_photo <- anti_join(effort_in, camera_summary, by = c("group", "camera"))
  if (nrow(no_photo) > 0) {
    message("  [注意] effort_file にあって写真の結果がないカメラ（クマ0回として数えます）:\n",
            paste0("    ", no_photo$group, " / ", no_photo$camera, collapse = "\n"))
  }
  not_listed <- anti_join(photo_period, effort_in, by = c("group", "camera"))
  if (nrow(not_listed) > 0) {
    message("  [注意] effort_file に書かれていないカメラ（写真の日付から計算します）:\n",
            paste0("    ", not_listed$group, " / ", not_listed$camera, collapse = "\n"))
  }
  effort <- bind_rows(effort_in %>% mutate(effort_source = "file"),
                      not_listed %>% mutate(effort_source = "photos", exclude = FALSE,
                                            note = NA_character_))
  if (any(effort$exclude)) {
    message("  地域全体の集計から除くカメラ（exclude = 1）:\n",
            paste0("    ", effort$group[effort$exclude], " / ", effort$camera[effort$exclude],
                   collapse = "\n"))
  }
}

camera_summary <- camera_summary %>%
  full_join(effort, by = c("group", "camera")) %>%
  mutate(
    across(c(n_images, n_images_no_time, n_sequences, n_bear_sequences), ~ coalesce(.x, 0L)),
    effort_days = as.numeric(parse_day(end_date) - parse_day(start_date)),
    effort_days = ifelse(!is.na(effort_days) & effort_days <= 0, NA_real_, effort_days),
    RAI_bear    = round(n_bear_sequences / effort_days * 100, 3)
  ) %>%
  rename(effort_start = start_date, effort_end = end_date) %>%
  select(group, camera, exclude, note, first_time, last_time, effort_start, effort_end,
         effort_days, effort_source, n_images, n_images_no_time, n_sequences,
         n_bear_sequences, RAI_bear, max_bear_score) %>%
  arrange(group, camera)

n_no_effort <- sum(is.na(camera_summary$effort_days))
if (n_no_effort > 0) {
  message("  [注意] 調査日数が計算できないカメラが ", n_no_effort,
          " 台あります（期間が1日未満、または日付が不明）。RAI_bear は空欄になり、",
          "地域全体の集計にも入りません。")
}

write_excel_csv(camera_summary, out("1_per_camera_summary.csv"), na = "")

# ---- 地域（1段目のフォルダ）ごとの撮影頻度 --------------------------------
# exclude = 1 のカメラと、調査日数が計算できないカメラを除いて合計する。
group_summary <- camera_summary %>%
  mutate(use = !exclude & !is.na(effort_days), rai_cam = RAI_bear) %>%
  group_by(group) %>%
  summarise(
    n_cameras           = n(),
    n_cameras_excluded  = sum(exclude),
    n_cameras_no_effort = sum(!exclude & is.na(effort_days)),
    n_cameras_used      = sum(use),
    effort_days_total   = sum(effort_days[use]),
    n_bear_sequences_total = sum(n_bear_sequences[use]),
    RAI_bear      = ifelse(effort_days_total > 0,
                           round(n_bear_sequences_total / effort_days_total * 100, 3), NA_real_),
    RAI_bear_mean = if (n_cameras_used > 0) round(mean(rai_cam[use]), 3) else NA_real_,
    excluded_cameras = paste(camera[exclude], collapse = ", "),
    .groups = "drop"
  ) %>%
  arrange(group)

write_excel_csv(group_summary, out("4_per_group_summary.csv"), na = "")
message("\n完了しました。結果は次のフォルダに保存されています:\n  ",
        normalizePath(output_dir))
