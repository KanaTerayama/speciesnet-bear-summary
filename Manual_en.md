# User Manual: Bear Detection and Summary Tool for Camera Trap Images (SpeciesNet)

## 1. What this tool does

This tool uses AI to automatically identify what appears in large numbers of images taken by camera traps (motion-triggered wildlife cameras).

- The AI identifies what appears in each image (bear, deer, human, empty, etc.).
- From those results, the tool summarizes **whether bears were captured** for each "sequence" and saves the results as tables.
- For each camera, it counts the number of sequences with bears and calculates the capture rate (number of captures per 100 days).
- For each area (first-level folder), it also calculates a capture rate across cameras. Cameras that had problems, such as falling over, can be excluded afterwards.

A "sequence" is a burst of images taken consecutively after a single camera trigger.
Even if the same bear appears in many consecutive images, it is counted as one occurrence.

Identification is done with "SpeciesNet", a free AI model released by Google.

> **Caution**: The AI makes mistakes. It can miss animals or confuse one species with another.
> When the results are used for important decisions, such as responding to bear sightings, always have a person check the images.

> **About the language of this tool**
> The scripts were written for Japanese users. **The messages shown while the scripts run are in Japanese.** This manual gives the original Japanese message together with an English translation (see Chapter 8).
> The batch file `1_run_SpeciesNet.bat` is saved in the Shift-JIS character encoding for Windows with the Japanese language setting. On Windows in other languages, the Japanese messages it prints may appear garbled. The processing itself is expected to work, but this has not been tested.

---

## 2. Files

| File | Purpose |
|---|---|
| `Manual_en.pdf` | This manual |
| `1_run_SpeciesNet.bat` | Step 1: classifies images with the AI (runs by double-clicking) |
| `2_summarize_SpeciesNet.R` | Step 2: summarizes the results for bears in tables by sequence, camera and area |

If you downloaded the tool from GitHub, the following files are also included. You do not need to open them to use the tool.

| File | Content |
|---|---|
| `README.md` / `README_en.md` | Introduction to the tool (Japanese and English) |
| `マニュアル.pdf` / `マニュアル.md` | Japanese version of this manual |
| `Manual_en.md` | Source text of this manual |
| `LICENSE` | License (see Chapter 9) |
| `CITATION.cff` | Information for citing the tool in publications (see Chapter 9) |

The work proceeds in this order: **"Preparation" → "Step 1: Classification" → "Step 2: Summary"**.

**When you receive the files (first time only)**

Windows marks files downloaded from the internet, such as from GitHub, and files received through file-sharing services or email as "came from another computer". With this mark, a warning may appear when you run `1_run_SpeciesNet.bat`. Before you start, remove the mark as follows.

1. **Right-click** `1_run_SpeciesNet.bat` → open **"Properties"**.
2. If the bottom of the "General" tab shows "Security: This file came from another computer…", **check "Unblock"** and click "OK".
   - If this item is not shown, you do not need to do anything.
   - If you received a ZIP file, do the same to the ZIP file before extracting it. This removes the mark from all files inside.

While downloading, your browser may block the file with a message such as "This file isn't commonly downloaded". In that case, choose "Keep" (or "Save") from the "…" menu next to the message.

---

## 3. Preparation (first time only)

### 3-1. Requirements

- A Windows PC (Windows 10 or 11)
- Free disk space: the size of your images + about 10 GB
- An internet connection the first time only (to download the software and the AI model)

> **If you use a PC at work, read 3-5 first.** Depending on your organization's rules and network restrictions, you may need to consult your IT department.

Classification takes a long time when there are many images (rough guide: several hours per 10,000 images on an ordinary PC).
It is faster on a PC with a graphics processing unit (GPU).

### 3-2. Install Miniforge

Miniforge is the base software needed to run SpeciesNet. It is free for organizations of any size.

1. Search for "Miniforge" and download the Windows installer (`Miniforge3-Windows-x86_64.exe`) from the distribution page (github.com/conda-forge/miniforge).
2. Open the downloaded file and follow the instructions. You can keep all the default settings.

> **About the similar "Anaconda" and "Miniconda"**
> Anaconda and Miniconda from Anaconda, Inc. may require a paid license for organizations with more than 200 employees or contractors (including government agencies and research institutions) when packages are downloaded from Anaconda's own repository.
> Miniforge uses only the free community repository (conda-forge), so no such license is needed.
> If Anaconda or Miniconda is already installed, check with your IT department whether your organization's rules allow you to use it.

### 3-3. Install SpeciesNet

1. Open **"Miniforge Prompt"** from the Start menu (a black window appears).
2. Paste the following three lines one at a time, pressing Enter after each. If you are asked `Proceed ([y]/n)?`, type `y` and press Enter.

```
conda create -n speciesnet python=3.11 -y
conda activate speciesnet
pip install speciesnet
```

3. When `Successfully installed ...` appears at the end, the installation is complete. You can close the black window.
   (This may take more than 10 minutes because several GB are downloaded.)

> `pip install speciesnet` installs the latest version of SpeciesNet. This tool has been tested with SpeciesNet 5.0.2. If Step 2 does not work correctly with a newer version, change the third line above to `pip install speciesnet==5.0.2` to install the tested version.

### 3-4. Install R and RStudio (used for Step 2)

1. Search for "R download" and install R for Windows from CRAN (cran.r-project.org).
   **R 4.2 or later is required.** If R is already installed, check the version shown in the RStudio Console. If it is older, reinstall R (older versions cannot read the Japanese text in the script and stop with an error).
2. Search for "RStudio download" and install RStudio Desktop (free) from posit.co.
3. Open RStudio, paste the following line into the "Console" pane at the lower left, and press Enter.

```
install.packages(c("jsonlite", "dplyr", "readr"))
```

### 3-5. Using a PC or network at work

Some organizations have rules or restrictions on installing software and downloading from the internet. If something does not work, show this section to your IT department and ask for help.

**Is it allowed to install the software?**
All software used by this tool is free. The conditions for use in organizations are as follows.

| Software | Cost and conditions |
|---|---|
| Miniforge | Free for organizations of any size |
| SpeciesNet | Free (Apache 2.0 license), released by Google |
| R and RStudio Desktop | Free |
| Anaconda and Miniconda (not used in this manual) | A paid license may be required for organizations with more than 200 people (see 3-2) |

**Internet destinations**
During preparation and the first classification, files are downloaded from places such as the following. If they are blocked on your network, ask for access.

| When | Download source |
|---|---|
| Installing Miniforge | github.com |
| `conda create` | conda.anaconda.org (the conda-forge repository; separate from Anaconda's paid repository) |
| `pip install speciesnet` | pypi.org, files.pythonhosted.org |
| First classification (AI model) | kaggle.com, github.com, etc. |
| Installing R packages | cran.r-project.org, etc. |

**If your workplace uses a proxy server**
If your workplace connects to the internet through a proxy server, set it as follows. Ask your IT department for the proxy address.

- In the black window of 3-3, first run the following two lines, then run `conda create` and the other commands.

  ```
  set HTTP_PROXY=http://proxy-address:port
  set HTTPS_PROXY=http://proxy-address:port
  ```

- Also write the same address in `PROXY` in `1_run_SpeciesNet.bat` (see 5-1).

**If you get an error containing "SSL" or "certificate"**
This happens when your workplace network inspects internet traffic. Do not try to fix it yourself. Show the error screen to your IT department (even if you find articles online suggesting that you turn off security checks, do not use them).

**Using a PC that is not connected to the internet**
One approach is to complete the preparation (3-2 to 3-4) and one trial classification on a PC with an internet connection first. Consult your IT department.

---

## 4. How to arrange the image folders

Put the images into **"two levels of folders"** as shown below.

```
D:\camera\images          ← top folder
├ 2025_spring             ← level 1: survey period, area, etc.
│ ├ CN01                  ← level 2: one folder per camera
│ │ ├ IMG0001.JPG
│ │ ├ IMG0002.JPG
│ │ └ …
│ └ CN02
└ 2025_autumn
   └ CN01
```

- The level-2 folder name (e.g. `CN01`) becomes the "camera name" in the results.
- Folder names may contain spaces. Japanese folder names also work on Japanese Windows.

---

## 5. Step 1: Classify the images with AI (1_run_SpeciesNet.bat)

### 5-1. Edit the settings

1. **Right-click** `1_run_SpeciesNet.bat` → **"Edit"** (or "Open with" → "Notepad").
2. Near the top of the file are the setting lines that begin with `set "`. Change them to suit your environment.
   - Only change the text between `=` and the closing `"`. Do not change any other lines.
   - On Windows in a language other than Japanese, the Japanese comments in the file may appear garbled. This is not a problem.

| Setting | What to write | Example |
|---|---|---|
| `INPUTDIR` | The top folder that contains the images | `D:\camera\images` |
| `SAVEDIR` | The folder where the results are saved | `D:\camera\results` |
| `COUNTRY` | The country where the images were taken, as a three-letter code (Japan is `JPN`) | `JPN` |
| `SUFFIX` | The end of the result file names (usually no need to change) | `_Sp2` |
| `PATTERN1` / `PATTERN2` | Limit the folders to process (`*` means all) | `CN*` (only folders starting with CN) |
| `CONDA_ENV` | The name of the environment created in 3-3 (usually no need to change). Leave blank if you installed SpeciesNet without Miniforge | `speciesnet` |
| `PROXY` | Only if your workplace uses a proxy server (see 3-5). Leave blank otherwise | `http://proxy.example.com:8080` |

> To copy a folder location, open the folder in File Explorer and click the address bar at the top.

3. Save the file (Ctrl+S) and close it. **Do not change the character encoding when saving** (in Notepad, use "Save", not "Save As" with a different encoding).

### 5-2. Run

1. **Double-click** `1_run_SpeciesNet.bat`.
2. A black window opens. After `使用する Python: …` ("Python in use: …"), the progress is shown as `==== 処理中: 2025_spring\CN01 ====` ("Processing: …").
3. When `すべての処理が終わりました。` ("All processing is complete.") appears, the run is finished. Press any key to close the window.

The results are saved in `SAVEDIR` as `level-1 folder name\camera name_Sp2.json`.

- If a blue screen saying "Windows protected your PC" appears when you double-click, click "More info", then click the "Run anyway" button that appears. If it appears every time, remove the mark as described in "When you receive the files" in Chapter 2.
- The first run takes several minutes to download the AI model.
- If the run stops partway, double-click the file again.

---

## 6. Step 2: Summarize the bear results (2_summarize_SpeciesNet.R)

### 6-1. Edit the settings

1. Open `2_summarize_SpeciesNet.R` in RStudio (you can also drag the file onto the RStudio window).
2. Edit the settings section near the top of the file, which is headed 「設定（ここだけ書き換えてください）」 ("Settings: edit only this part").

| Setting | What to write | Example |
|---|---|---|
| `speciesnet_dir` | The same folder as `SAVEDIR` in Step 1 | `"D:/camera/results"` |
| `output_dir` | The folder where the tables are saved | `"D:/camera/summary"` |
| `json_suffix` | The same as `SUFFIX` in Step 1 | `"_Sp2"` |
| `sequence_gap_sec` | The time gap (in seconds) within which images belong to the same sequence. Usually no need to change | `60` |
| `photo_dir_old` / `photo_dir_new` | Only if you moved the images after Step 1 (see 6-3) | `""` (leave blank) |
| `effort_file` | A table of camera deployment periods (see 6-4). Leave blank if you do not have one | `"D:/camera/effort.csv"` |

**Write folder separators as `/` (forward slash).** The script does not work with `\`.
(Example: `D:\camera\results` → `"D:/camera/results"`)

### 6-2. Run

1. Click the **"Source"** button at the upper right of the RStudio editor.
2. When `完了しました。` ("Completed.") appears in the Console, the run is finished.

### 6-3. How it works (things you should know)

- **The shooting time is read from the images.** Because the AI results do not contain the shooting time, the script reads the date and time recorded inside each image file.
  - The date stamp printed on the top or bottom of an image is not used. Its position differs by manufacturer, but the date and time inside the file are recorded in a common standard (Exif) used by all manufacturers, so they can be read regardless of the camera make.
  - Images without a recorded shooting time, and images that cannot be found, are treated as "time unknown" and each is counted as a separate sequence. Their number is shown in the `n_images_no_time` column.
  - The file's "date modified" is not used, because it changes to the time of copying or downloading.
- **Run the script while the images are accessible.** The images classified in Step 1 must still be in the same location.
  - If you moved the images (including when the drive letter of a USB drive changed from `D:` to `E:`), write the image folder used in Step 1 in `photo_dir_old` and the current image folder in `photo_dir_new`.
    (Example: `photo_dir_old <- "D:/camera/images"`, `photo_dir_new <- "E:/camera/images"`)
- **It takes time when there are many images**, because the script opens each image to read its date and time (rough guide: a few minutes per 10,000 images on the PC itself, and several times longer on a shared network folder).
  - **From the second run on, it is faster.** The shooting times that were read are stored in `photo_times_cache.csv` in `output_dir` and reused in the next run. The file remains after you shut down the PC, so you can correct the deployment table days later and run the script again without rereading the images.
  - Only images that were added, replaced (changed size or date modified) or moved since the last run are read again.
  - You may delete `photo_times_cache.csv`. The next run will simply read all images again, and the results will not change.
  - Images stored in cloud storage such as OneDrive are downloaded each time they are read, which is very slow. Put them on the PC itself or on an external drive before running.
- Images from the same camera taken within `sequence_gap_sec` (default 60 seconds) of the previous image belong to the same sequence.
- Each sequence is judged by **the classification of the image with the highest AI confidence score**, excluding images classified as "empty" or "no result". If that classification is a bear, the sequence counts as a "sequence with a bear".
- **What counts as a bear**: every AI classification in the bear family (Ursidae) counts as a bear. When unsure, the AI answers with a broader name, but any of the following counts as a bear.
  - Identified to species: `asiatic black bear`, `brown bear`, etc.
  - Identified to genus: `ursus species` (some species of the genus *Ursus*)
  - Identified to family: `bear family`
- **What does not count as a bear**: classifications broader than the bear family, such as `carnivorous mammal`, `mammal` and `animal`, are not counted as bears. These classifications also include many other animals, such as raccoon dogs, wild boar and serows, so counting all of them as bears would make the number of bear captures too high.

> **Limitation: sequences not judged as bears may still contain bears.**
> The AI gives a broad answer when it cannot narrow down the species from the image, for example when only part of the body (such as the rump or legs) is visible, or when the image is dark, distant, blurred or partly hidden by vegetation. In other words, a sequence classified as `carnivorous mammal`, `mammal` or `animal` has not been confirmed to be "not a bear". It means "the AI could not tell whether it was a bear".
> In addition, even when a bear is present, the AI may confuse it with another animal or classify the image as `blank` (empty).
> If missed bears are a concern, also check the images of these sequences using steps 4 and 5 of "Recommended checks" in Chapter 7.

### 6-4. Capture rate (RAI) and survey days

For each camera, the script calculates **how many times bears were captured per 100 days** (the capture rate, also called the relative abundance index, RAI).

```
Capture rate (RAI) = number of sequences with bears ÷ survey days × 100
```

This number makes cameras comparable even when they were deployed for different numbers of days.
Survey days (retrieval date − setup date) are determined in one of two ways.

| Method | How survey days are determined | `effort_source` in the table |
|---|---|---|
| No deployment table (`effort_file` is blank) | From the date of the first image to the date of the last image | `photos` |
| With a deployment table | From the setup date to the retrieval date written in the table | `file` |

If you have records of setup and retrieval dates, **we recommend preparing the table**. When calculated from image dates, the days between setup and the first image are not included, so the survey period can be shorter than it really was.

**How to create the deployment table**

1. First, run the script once with `effort_file` blank. `3_effort_template.csv` is created in `output_dir` (it contains periods estimated from the image dates).
2. Open it in Excel and correct `start_date` (setup date) and `end_date` (retrieval date) according to your records. Write dates as `2025-08-27` or `2025/8/27`. For cameras that had problems, write `1` in `exclude`.
3. **Save it under a different name** (e.g. `effort.csv`). If you run the script with `effort_file` blank, `3_effort_template.csv` is recreated and your corrections would be lost.
4. Write the location of that file in `effort_file` and run the script again. When `effort_file` is specified, the template is not created.

| Column | What to write |
|---|---|
| `group` | The level-1 folder name (do not change) |
| `camera` | The camera name (do not change) |
| `start_date` | Setup date |
| `end_date` | Retrieval date |
| `last_time` | Date and time of the last image (**for reference only; no need to edit**). Compare it with `end_date` when you correct the retrieval date |
| `exclude` | `1` for cameras that had problems. Leave blank otherwise (see "Excluding cameras that had problems" below) |
| `note` | Notes (such as the reason for exclusion). Write anything you like |

The `last_time`, `exclude` and `note` columns are optional (tables made earlier can still be used). `last_time` is not used when the table is read.

- **Cameras that took no images at all** (an empty camera folder, or no folder) appear neither in the template nor in the summary. Because there are no AI results, the script cannot know that such a camera existed. If you add a row for the camera (`group`, `camera`, setup date and retrieval date) to the deployment table yourself, it is added to the summary with "0 bear captures".
  - Cameras that took images but captured no bears appear in the summary automatically (0 bear captures). You do not need to add them.
  - If a camera broke down and took no images, add a row and set `exclude` to `1` (see the next item).
- **For cameras that stopped working partway through** (for example, because the batteries ran out), set `end_date` to the last day the camera was working properly. If you leave the retrieval date, the survey period becomes too long and the capture rate too low. Cameras whose `last_time` (date and time of the last image) is well before the retrieval date may have stopped working.
- If a `camera` name starts with 0, such as `01`, Excel may change it to `1`. In that case, restore the original name before saving.

**Excluding cameras that had problems**

Cameras that could not record normally, because they fell over, were knocked out of position, were stolen, broke down or were set up incorrectly, distort the capture rate for the whole area if their numbers are included.
For such cameras, write `1` in the `exclude` column of the deployment table. Writing the reason in the `note` column helps when you review the results later.

| group | camera | start_date | end_date | exclude | note |
|---|---|---|---|---|---|
| 2025_area1 | CN01 | 2025-08-27 | 2025-10-27 | | |
| 2025_area1 | CN02 | 2025-08-27 | 2025-10-27 | 1 | Fell over in mid-September |
| 2025_area1 | CN03 | 2025-08-27 | 2025-10-27 | | |

- Cameras with `exclude` set to `1` still appear in the per-camera summary (`1_per_camera_summary.csv`). They are excluded only from the per-area summary (`4_per_group_summary.csv`).
- If you notice a problem after looking at the images, add `exclude` to the table and run Step 2 again. The per-area summary is recalculated (you do not need to repeat Step 1).
- Besides `1`, the values `TRUE`, `○` and `除外` are also read as "exclude". A blank or `0` means "use".

**Capture rate for the whole area**

`4_per_group_summary.csv` gives the following two capture rates for each level-1 folder (area or survey period). Both are calculated excluding cameras with `exclude` set to `1` and cameras whose survey days could not be calculated.

```
RAI_bear      = total bear sequences of the cameras used ÷ total survey days of the cameras used × 100
RAI_bear_mean = average of the capture rates (RAI_bear) of the cameras used
```

- `RAI_bear` (pooled method) represents, for the whole area, "how many bear captures would be expected if one camera were deployed for 100 days". Cameras with longer survey periods have more influence.
- `RAI_bear_mean` (mean of per-camera values) gives every camera the same weight. It is more easily affected by cameras with short survey periods.
- Normally, use `RAI_bear`. When the survey periods of the cameras differ greatly, compare both.

---

## 7. How to read the output tables

The following files are created in `output_dir`. CSV files can be opened in Excel.

| File | Content |
|---|---|
| `1_per_camera_summary.csv` | Summary by camera (**look at this first**) |
| `2_per_sequence.csv` | Results by sequence |
| `3_effort_template.csv` | Template for the deployment table. Created only when `effort_file` is blank (see 6-4) |
| `4_per_group_summary.csv` | Summary by area (level-1 folder). Capture rates excluding cameras that had problems (see 6-4) |
| `photo_times_cache.csv` | Stored shooting times of each image (used to make the next run faster; you do not need to look at it; see 6-3) |

### Summary by camera (1_per_camera_summary.csv)

| Column | Meaning |
|---|---|
| `group` | Level-1 folder name (survey period or area) |
| `camera` | Camera name (level-2 folder name) |
| `exclude` | `TRUE`: camera marked "exclude" in the deployment table. `FALSE`: camera used |
| `note` | The `note` column of the deployment table |
| `first_time` / `last_time` | Date and time of the first and last images |
| `effort_start` / `effort_end` | Setup and retrieval dates used to calculate survey days |
| `effort_days` | Survey days |
| `effort_source` | How survey days were determined (`file`: deployment table, `photos`: image dates) |
| `n_images` | Number of images |
| `n_images_no_time` | Number of images whose shooting time is unknown (if many, see 6-3) |
| `n_sequences` | Number of sequences |
| `n_bear_sequences` | **Number of sequences judged to contain bears** |
| `RAI_bear` | **Bear capture rate (captures per 100 days)** (see 6-4) |
| `max_bear_score` | The highest confidence score among the sequences judged as bears |

### Summary by area (4_per_group_summary.csv)

| Column | Meaning |
|---|---|
| `group` | Level-1 folder name (survey period or area) |
| `n_cameras` | Number of cameras (all) |
| `n_cameras_excluded` | Number of excluded cameras (`exclude` is `1`) |
| `n_cameras_no_effort` | Number of cameras excluded because survey days could not be calculated |
| `n_cameras_used` | Number of cameras used in the calculation |
| `effort_days_total` | Total survey days of the cameras used |
| `n_bear_sequences_total` | Total number of bear sequences of the cameras used |
| `RAI_bear` | **Bear capture rate for the whole area** (pooled method; see 6-4) |
| `RAI_bear_mean` | Average of the per-camera capture rates (see 6-4) |
| `excluded_cameras` | Names of the excluded cameras |

### Results by sequence (2_per_sequence.csv)

| Column | Meaning |
|---|---|
| `group` | Level-1 folder name (survey period or area) |
| `camera` | Camera name (level-2 folder name) |
| `sequence_id` | Sequence ID (level-1 folder name_camera name_serial number) |
| `start_time` / `end_time` | Date and time of the first and last images in the sequence |
| `n_images` | Number of images in the sequence |
| `bear` | **`TRUE` if judged as a bear**, otherwise `FALSE` |
| `best_name` | The AI classification of the image used to judge the sequence |
| `best_score` | The confidence score of that image, from 0 to 1. The closer to 1, the more confident |
| `n_bear_images` | Number of images in the sequence classified as bears |
| `n_images_no_time` | Number of images whose shooting time is unknown (1 means the sequence consists of a single image with an unknown time) |
| `best_filepath` | Location of the image used to judge the sequence |

Examples of names given by the AI: `blank` (empty), `human`, `animal` (an animal of unknown type), `no cv result` (could not be classified), `failure` (could not be classified, e.g. because the image is damaged), `asiatic black bear`, `brown bear`, `ursus species` (genus *Ursus*), `bear family` (family Ursidae), `carnivorous mammal`, etc.

### Recommended checks

1. In `1_per_camera_summary.csv`, find cameras with `n_bear_sequences` of 1 or more.
2. Open `2_per_sequence.csv` in Excel and filter the `bear` column to `TRUE`.
3. Open the image shown in `best_filepath` and check that it really is a bear.

If missed bears are a concern, also check the following (see "Limitation" in 6-3).

4. Filter `best_name` to `carnivorous mammal`, `mammal` and `animal`, open the images and check whether a bear is present.
5. Also check rows where `bear` is `FALSE` but `n_bear_images` is 1 or more. In these sequences, some images were classified as bears, but another image's classification had a higher confidence score, so the sequence was not judged as a bear.

> The AI may confuse bears with other animals (wild boar, serows, dark shadows, etc.) or miss them.
> Check sequences with a low `best_score` (as a rough guide, below 0.8) with particular care.

---

## 8. Troubleshooting

The messages shown by the scripts are in Japanese. The tables below give the Japanese message and its English translation.

**Step 1 (batch file)**

| Symptom or message | What to check |
|---|---|
| Double-clicking shows "Windows protected your PC" | Click "More info" → "Run anyway". If it appears every time, right-click the file → "Properties" → check "Unblock" → "OK" (Chapter 2) |
| Nothing happens when you double-click, or "Access is denied" appears | Running batch files may be blocked on your work PC. Consult your IT department |
| 「SpeciesNet が見つかりません」<br>"SpeciesNet was not found" | Check that the steps in 3-3 were completed and that `CONDA_ENV` is set to `speciesnet` |
| 「conda の環境『○○』が見つからないか、切り替えられませんでした」<br>"The conda environment '…' was not found or could not be activated" | Check that `CONDA_ENV` matches the name of the environment created in 3-3 (type `conda env list` in Miniforge Prompt to see the list). If classification continues afterwards, another Python installed on the PC is being used. The results can be used, but if you are concerned, set `CONDA_ENV` to the correct name or leave it blank |
| 「処理するフォルダが見つかりませんでした」<br>"No folders to process were found" | Check that the images are arranged in two levels, "level 1\camera\images" (Chapter 4), and that `INPUTDIR` is correct |
| 「写真のフォルダが見つかりません」<br>"The image folder was not found" | Check that `INPUTDIR` is correct |
| 「○○ の処理でエラーが出ました」<br>"An error occurred while processing ○○" | Classification failed for the camera shown. Its result file may be missing or incomplete. Note the English error shown just above, check the camera's image folder for problems such as damaged images, and double-click the batch file again. The results for the other cameras can be used |
| The black window closes immediately | Right-click the file → "Edit" and check the settings for typing mistakes |
| An error containing "SSL" or "certificate" | A restriction of your workplace network. See 3-5 and consult your IT department |
| Downloading does not progress or fails on the first run | Possibly a restriction of your workplace network. Check the `PROXY` setting (3-5) |

**Step 2 (R script)**

| Symptom or message | What to check |
|---|---|
| 「speciesnet_dir のフォルダが見つかりません」<br>"The speciesnet_dir folder was not found" | Check that the location of the `speciesnet_dir` folder is correct and that separators are `/` |
| 「結果ファイル（…）が見つかりません」<br>"Result files (…) were not found" | Check that `speciesnet_dir` is the same as `SAVEDIR` in Step 1, that separators are `/`, and that `json_suffix` is the same as `SUFFIX` in Step 1 |
| The script does not start and an error such as 「不正なマルチバイト文字」 ("invalid multibyte character") appears | R may be too old. Install R 4.2 or later |
| 「写真が1枚も見つからず…」<br>"No images were found at all…" | Check that the images classified in Step 1 are still in the same location. If you moved them, set `photo_dir_old` / `photo_dir_new` (6-3) |
| 「見つからない写真が ○ 枚あります」<br>"○ images were not found" | Some images were deleted or moved. They are counted as time unknown |
| 「撮影日時が記録されていない写真が ○ 枚あります」<br>"○ images have no recorded shooting time" | These images contain no shooting time (non-JPEG images, or images whose date was removed by editing software, etc.). They are counted one by one as time unknown, so the number of sequences will be somewhat high |
| 「撮影時刻の控えを保存できませんでした」<br>"The stored shooting times could not be saved" | This does not affect the results. Check that you can write to `output_dir` and that `photo_times_cache.csv` is not open in Excel or another program. Without the stored times, the next run will read all images again and take longer |
| 「effort_file が見つかりません」<br>"effort_file was not found" | Check that the location and name of the file in `effort_file` are correct and that separators are `/` |
| 「effort_file の日付が読めない行があります」<br>"Some rows in effort_file have unreadable dates" | Correct the dates of the listed cameras to the form `2025-08-27` |
| 「effort_file の exclude 列に読めない値があります」<br>"The exclude column of effort_file has unreadable values" | Change `exclude` of the listed cameras to `1` to exclude, or blank to use |
| 「effort_file に必要な列がありません」<br>"effort_file is missing required columns" | Check that the first row (column names) is `group,camera,start_date,end_date` |
| 「effort_file に書かれていないカメラ」<br>"Cameras not listed in effort_file" | Survey days for these cameras are calculated from image dates. Add rows to the table, or correct typing mistakes in `group` / `camera` (e.g. a lost leading 0) |
| 「effort_file にあって写真の結果がないカメラ（クマ0回として数えます）」<br>"Cameras in effort_file with no image results (counted as 0 bears)" | Not an error. This is shown for cameras added to the table that took no images (6-4) |
| 「調査日数が計算できないカメラ」<br>"Cameras whose survey days cannot be calculated" | Check that the setup and retrieval dates are not the same day. For cameras with images from only one day, prepare a deployment table |
| 「次のパッケージが入っていません」<br>"The following packages are not installed" | Paste the `install.packages(...)` line shown on the screen into the Console and run it |
| Japanese text in the script appears garbled | In RStudio, choose "File → Reopen with Encoding → UTF-8" |

---

## 9. Handling precautions

- **Images of people**: the result tables (including `photo_times_cache.csv`) contain the locations of images. Take care with personal information when sharing images that show survey staff or passers-by, or lists of such images, outside your organization.
- **Locations of rare animals**: combining camera locations with animal records can reveal where animals live. Take care when publishing them.
- **License**: the files of this tool (scripts and manuals) are released under the MIT License. Anyone may use, modify and redistribute them freely, but they come without warranty. SpeciesNet is separate software that is not included in this tool; it is released by Google under the Apache 2.0 license. When you use SpeciesNet, follow its license.
- **Use in publications**: please cite **both** of the following.
  - This tool: cite it as shown under "Cite this repository" on its GitHub page (github.com/KanaTerayama/speciesnet-bear-summary) (also given in `CITATION.cff`).
  - SpeciesNet: Gadot T, Istrate Ș, Kim H, Morris D, Beery S, Birch T, Ahumada J (2024) To crop or not to crop: Comparing whole-image and cropped classification on a large dataset of camera trap images. IET Computer Vision 18(8): 1193–1208. https://doi.org/10.1049/cvi2.12318
  - Stating the SpeciesNet version you used (e.g. 5.0.2) in your methods section helps others reproduce your results.
