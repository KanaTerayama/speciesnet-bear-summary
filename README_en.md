[日本語](README.md) | **English**

# Bear detection and summary tool for camera trap images using SpeciesNet

This tool classifies large numbers of camera trap images with [SpeciesNet](https://github.com/google/cameratrapai), a free AI model released by Google, and summarizes **whether bears were captured**.

- The AI identifies what appears in each image (bear, deer, human, empty, etc.).
- The results are grouped into "sequences" (bursts of images taken consecutively after a single camera trigger), and each sequence is marked as bear or not.
- The tool calculates the bear capture rate (number of bear sequences per 100 camera-days) for each camera and for each area.

> [!WARNING]
> **The AI makes mistakes.**
> It may confuse bears with other animals, miss bears, or classify other animals as bears.
> **When the results are used for important decisions, such as responding to bear sightings, always have a person check the images.**
> Do not make decisions based solely on the output of this tool.

> [!NOTE]
> An English manual (`Manual_en.pdf`) is available, but **the messages shown by the scripts are in Japanese only**. The English manual gives each Japanese message with an English translation.
> The batch file is designed for Windows with the Japanese language setting. On Windows in other languages, the Japanese messages may not display correctly. The processing itself is expected to work, but this has not been tested.

## How to download

> [!IMPORTANT]
> **Do not copy and paste file contents from the GitHub page.**
> `1_run_SpeciesNet.bat` is saved in the Shift-JIS character encoding so that it runs correctly on Japanese Windows.
> GitHub displays its Japanese text as garbled characters, but the downloaded file is correct.
> If you copy the text from the page and paste it into Notepad or another editor, the encoding changes and the file will not work correctly.

Download the files in one of the following ways:

- **From Releases**: open the latest version under "Releases" on the right side of this page and download the ZIP file.
- **With Download ZIP**: click the green "Code" button at the top of this page, then "Download ZIP".

**Before extracting** the downloaded ZIP file, right-click it → "Properties" → check "Unblock" at the bottom → "OK".
Otherwise, Windows may show a security warning when you run the batch file (see Chapter 2 of `Manual_en.pdf`).

## Files

| File | Purpose |
|---|---|
| `Manual_en.pdf` | User manual in English (**read this first**) |
| `マニュアル.pdf` | User manual in Japanese |
| `1_run_SpeciesNet.bat` | Step 1: classify images with SpeciesNet (double-click to run) |
| `2_summarize_SpeciesNet.R` | Step 2: summarize the results for bears by sequence, camera and area |
| `Manual_en.md` / `マニュアル.md` | Source text of the manuals (same content as the PDFs) |

Everything from preparation to usage is described in `Manual_en.pdf`. The overview below is a short summary.

## Overview of the workflow

1. **Arrange the images in two folder levels**: `top folder\area or survey\camera\images`. The camera folder name becomes the camera name in the results.
2. **Step 1 (`1_run_SpeciesNet.bat`)**: set the input folder, the output folder and the country code (e.g. `JPN`) at the top of the file, then double-click it. SpeciesNet runs for each camera folder and saves one JSON file per camera.
3. **Step 2 (`2_summarize_SpeciesNet.R`)**: set the folders at the top of the script and click "Source" in RStudio. The script:
   - reads the shooting date and time from the Exif data of each image, and groups images taken within 60 seconds of each other at the same camera into one sequence;
   - judges each sequence by the image with the highest confidence score, excluding empty or unclassifiable images; any classification in the family Ursidae (at the family, genus or species level) counts as a bear;
   - calculates the capture rate as `number of bear sequences ÷ survey days × 100`. Survey days are taken from an optional table of setup and retrieval dates, or otherwise estimated from the dates of the first and last images;
   - calculates the capture rate for each area, excluding cameras marked as having problems (e.g. a camera that fell over) in that table.

Classifications coarser than the family level, such as `carnivorous mammal`, `mammal` and `animal`, are not counted as bears. Bears may still appear in such sequences, so check those images if missed detections matter.

## Tested environment

| Software | Version |
|---|---|
| Windows | 10 (not tested on 11) |
| SpeciesNet | 5.0.2 |
| Python | 3.11 |
| R | 4.4.2 (**4.2 or later is required**) |
| R packages | jsonlite 2.0.0, dplyr 1.2.0, readr 2.2.0 |

If the SpeciesNet output format changes in a future version, Step 2 may stop working.

## Support

This tool is provided as is.
**We are unable to respond individually to questions about usage or to bug reports.** Thank you for your understanding.
For troubleshooting, see Chapter 8 of `Manual_en.pdf`.

## About SpeciesNet

SpeciesNet is an AI model released by Google. **SpeciesNet is not included in this repository.** Please install it yourself from its official distribution by following the manual.
If you use it in a publication, please cite the SpeciesNet paper in addition to this tool (the reference is given under "Authors and citation" below).

## Authors and citation

Authors: Kana Terayama, Kahoko Tochigi, Keita Fukasawa

If you use this tool in a publication, please cite **both** of the following.

1. **This tool**: cite it as shown under "Cite this repository" on the right side of this page (based on `CITATION.cff`).
2. **SpeciesNet**: this tool uses SpeciesNet for classification, so please also cite the SpeciesNet paper.

   > Gadot T, Istrate Ș, Kim H, Morris D, Beery S, Birch T, Ahumada J (2024) To crop or not to crop: Comparing whole-image and cropped classification on a large dataset of camera trap images. IET Computer Vision 18(8): 1193–1208. https://doi.org/10.1049/cvi2.12318

Stating the SpeciesNet version you used (e.g. 5.0.2) in your methods section helps others reproduce your results.

## License

**The files in this repository** (scripts, manuals, READMEs, etc.) are released under the [MIT License](LICENSE). Anyone may use, modify and redistribute them freely.

**The MIT License does not apply to SpeciesNet.** SpeciesNet is separate software released by Google under its own license.

| Component | License | Source |
|---|---|---|
| Files in this repository | MIT | This repository |
| SpeciesNet code | Apache 2.0 | [github.com/google/cameratrapai](https://github.com/google/cameratrapai) (installed with pip) |
| SpeciesNet model weights | Apache 2.0 | Kaggle (downloaded automatically on the first run) |

- When you use SpeciesNet, follow its license (Apache 2.0).
- If you redistribute or modify SpeciesNet, you must also follow its license. The MIT License of this repository does not grant any rights to SpeciesNet.
- This tool was created independently and is not affiliated with, endorsed by or supported by Google or the SpeciesNet developers.

This tool is provided **without warranty**. The authors are not liable for any damages arising from the use of this tool or its results (see [LICENSE](LICENSE) for details).
