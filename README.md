# BitPlayer

Last Update 2026/12/15

***
BitPlayer is the Matlab app for
1. Recoding with DAQ (NI DAQ device) 
1. Video Recording (Point Gray USB Cam) with IMAQ
1. Visual stimuli with PTB3.
---

## Requirements
- Matlab R2022a
    - GUIs are created using appdesigner
- Windows PC for BitPlayer-DAQ
- Ubuntu for -PTB & -Analysys
- [Python (ver 3.8 or 3.9 is compatible for Matlab 2022a)](https://jp.mathworks.com/support/requirements/python-compatibility.html)

### DAQ
- Windows 11
- Matlab R2022a
    - DAQ toolbox
    - IMAQ toolbox
    - Image Acquisition Toolbox Support Package for Point Grey Hardware
- NI DAQ (USB 6341 (BNC))
- USB3 Camera, [FLIR Grasshopper3 USB](https://www.flir.jp/products/grasshopper3-usb3/?model=GS3-U3-23S6M-C&vertical=machine+vision&segment=iis)

- [iRecHS2](https://staff.aist.go.jp/k.matsuda/iRecHS2/index_j.html) software (by Dr. Matsuda)
    - Windows 11 (10, 8, 7)
    - Grasshopper3
    - [Contec DAC 1604L-LPF](https://www.contec.com/jp/products-services/daq-control/pc-helper/pcie-card/ao-1604l-lpe/specification/)
        - 端子台
        - ケーブル

### PTB
- Ubuntu 22.04.5 LTS (2022/1/12)
- Matlab R2022a
    - Psychtoolbox3 -> [Install for Linux](http://psychtoolbox.org/download#Linux)

PTB & DAQ are synchronized by serial communication by monitoring trigger condition
- USB to Serial (RS232) conversion device, [sample1](https://www.amazon.co.jp/gp/product/B00QUZY4UG/ref=ppx_yo_dt_b_asin_title_o02_s00?ie=UTF8&psc=1), [sample2](https://www.amazon.co.jp/dp/B07BBPX8B8/ref=redir_mobile_desktop?_encoding=UTF8&aaxitk=b4562da571740fa03e0eaec0f085e3e6&content-id=amzn1.sym.74628ee6-91f7-498f-9ee3-48ebe7802b64%3Aamzn1.sym.74628ee6-91f7-498f-9ee3-48ebe7802b64&hsa_cr_id=1826034210703&pd_rd_plhdr=t&pd_rd_r=21858199-a496-4344-984a-a2421f3c8821&pd_rd_w=iBz1R&pd_rd_wg=KwAnd&qid=1673485061&ref_=sbx_be_s_sparkle_mcd_asin_1_img&sr=1-2-ac08f2b1-eb5b-4f1a-aa64-9e8f448c33ed)

### Analysys
- Developped in Ubuntu 20.04.5 LTS (macOS and Windows not tested)
- Matlab R2022a
- Python 3.8 or 3.9
    - reading meatadata from .oif file OIF2TIF
    - pandas, numpy, scipy
___
## Visual Stimulation using PTB3
1. Uni:Simple spot (full screen)
1. Fine mapping (spot on grid within a limitted area)
1. Fine mapping Free (spot random position within a limitted area)
1. Size Random 
1. Looming
1. Sinusoidal, Shifting Grating, Gabor
1. Random dot motion
1. Moving bar (fixed bar height)
1. Static bar (fixed bar height)
1. Moving Spot
1. Image Presentation (under development)
1. Decode SC_v2 (RandomCheckerPattern + some figures)
1. Decode Test_V2 (Simple figure + alphabet)
1. ImageNet train
1. ImageNet test
1. Search V1_Coarse
1. Search V1_Fine
1. 2points, black/white (under development)

### How to add new stimulation
1. Add name of new stimulation @./PTB/CheckParams/gui_ini.m
1. Add GUI setting in appdesigner
    1. Add position info in GUI function PatternDropDownValueChanged
1. Add other GUI settings @./PTB/GUI/Set_StimPattern.m
1. Add procedure of the new stim @./PTB/Stim/VisStimON.m
1. Add text info during stimu presentation ./PTB/GUI/ShowStimInfo.m
1. Save stimulus-specific parameters ./PTB/CheckParams/Get_ParamsSave.m
___
## DAQ channel configuration (see DAQ/Params/DAQ_ini.m)
From 2026-12-14. Columns of the saved data (CaptureData). New channels are only added at the end, so the column numbers stay the same.

| Column | Channel | Signal | Range |
|---|---|---|---|
| 1 | AI0 | Camera strobe (exposure = LOW) | ±10 V |
| 2 | AI1 | Not used (shorted) | |
| 3 | AI2 | Photo sensor (TIA board) | ±1 V |
| 4 | AI3 | Trigger monitor | ±10 V |
| 5 | AI4 | TTL monitor | ±10 V |
| 6 | AI5 | Not used (shorted) | |
| 7 | ctr0 | Rotary encoder | |
| 8 | P0.4 | RTS (PTB trigger) | digital |
| 9 | P0.5 | Lick TTL (reward board D7) | digital |
| 10 | P0.6 | Valve TTL (reward board D2) | digital |

The camera strobe pulses all the time, also between trials (the camera keeps running); this is normal.

Earlier use (kept for old data):
- Until 2026-12-06 (iRecHS2 on another Windows PC): AI0 pupil horizontal, AI1 pupil vertical, AI2 photo sensor, AI3 trigger monitor, AI4 pupil size (not good).
- 2026-12-07 to 12-11: AI1 TTL monitor.

## Recording with the eye camera (BitPlayer-DAQ, from 2026-12)
1. Start BitPlayer_daq. After replacing any .m file, restart the app (the plots are made only at start-up).
1. Camera: press **Camera OFF** (it turns ON), then **Preview**. Use **Adujst ROI** to choose the eye area. The ROI is kept for the next time; an ROI smaller than 220 x 180 px is enlarged around its centre.
1. Session information: press **Config** (IMAQ panel) to change strain, illumination, lens, µm/px, LED dial (optional, the dial is approximate) and a note.
    - OK keeps the values for later sessions, and also applies them to the session being recorded (trials already saved keep the old values).
    - Cancel changes nothing.
    - The values are not asked at DAQ START. The last values are used; the first defaults are in DAQ/Video/camera_config.m (`cfg.session_defaults`). Set `cfg.ask_session_info = true` to be asked every session.
    - The mouse ID comes from the Mouse ID box. The visual stimulus is recorded by PTB.
1. Enter the Mouse ID, press **SAVE CAM ON** (a new Movie_N folder) and **SAVE-ON**, then **DAQ START**. The command window shows `Session info saved: ...`. MATLAB warnings appear only in the command window.
1. **DAQ STOP**: the movies of the session are converted to mp4 automatically (progress bar; DAQ START is disabled while it runs). Cancel stops after the current movie; convert the rest later with `convert_session_movies(movieDir)`. The .avi files are kept (`cfg.convert_delete_original = false`).

Live plots:
- Top: TTL monitor (AI4), lick (x4) and valve (x3). Lick and valve are 0/1 signals, multiplied by 4 and 3 so that the lines do not overlap.
- Bottom (after each trial): photo sensor (left axis) and trigger monitor (right axis).

Files in Movie_N:
- trial_XXX.avi: original movie (Motion JPEG, Q90).
- trial_XXX.mp4: H.264, CRF 16, yuvj420p (opens in QuickTime, Fiji, VLC, OpenCV, DeepLabCut).
- trial_XXX_frames.mat: time of each frame from the camera strobe (frame k = strobe k+2 of the burst), stimulus onset from the photo sensor, and the session information.
- session_info.txt, convert_log.csv.

Settings (camera, exposure, trigger, ROI, conversion): DAQ/Video/camera_config.m.

### Copy data without the .avi files
```matlab
src = 'C:\Users\<user>\Research\BitPlayerData';   % data folder of BitPlayer-DAQ
dst = '\\<server>\<share>';   % Samba share; open it once in Explorer first (password)
transfer_without_avi(src, dst, DryRun=true)   % list only
transfer_without_avi(src, dst)                % copy
transfer_without_avi(src, dst, Since='20261208')   % first time only
```
Each dated folder is sent once (transfer_history.csv); a folder dated today is sent again next time. Log: transfer_log.txt. Details: `help transfer_without_avi`.

### Pupil analysis
Python tracker without DeepLabCut: Analysis/Pupil (branch pupil-analysis), see its README. If the ok rate of a session is low (e.g. below 80 %), use DeepLabCut for the whole session or dataset; do not mix the two methods frame by frame.

***
## Change history
2026/12/15
* Session information: no dialog at DAQ START; changed with the Config button (edit_session_info). Stimulus note removed, LED dial optional.
* Live plots: top = TTL monitor (AI4) / lick / valve, bottom = photo sensor / trigger monitor.
* DAQ_ini: AI2 ±1 V, TTL monitor on AI4, lick/valve TTL on P0.5/P0.6 (columns 9-10).

2026/12/07-12/11
* Camera strobe on AI0 gives the time of every frame (trial_XXX_frames.mat).
* Wider ROI, ROI reselection, session information.
* Automatic mp4 conversion after DAQ STOP; transfer_without_avi.

2024/09/19
* Modify RandomChecer for Decoding project.
* Reduce the number of pixels (ex., 5x5)
* Remove version info from stim name of Decode SC(test)"_v2"; but the older code are kept.

2024/04/18
* Add ImageNet stim.
* Keep a order of training image across sessions.
* Subset of test images are selected because of the limited number of stim presentation. 

2024/03/13
* Update Decode SC/test v2. Each patch of Random checker is generate as white/black/2x2 small cecker
* Update stim/bg luminace setting, double to uint8 (0-255).


2024/03/04
* Add MovingBar stim(rand8) before DecodeSC/Test stimulus.
* Keep previouse setting for MoivingBar, DecodeSC/Test

2024/01/18
* Merge update PTB. Add stimuli for Decording SC.

2023/06-12
* Add Image Presentation

2023/03/21-23
* Fix loop structure in DAQ recording.
* Fix bootstrap in Analysys

2022/03/20
* Update Analysys.
* Use version info as txt file.

2022/03/03
* Running test OK for DAQ+PTB and trigger FV10
* Data load is OK for Analsys. Need to make stimulus specific analysys.

2022/02/26
* Developping Analysis app (Analysys + 2P)

2022/01/31
* Change settings of the capturing video from uncompress AVI to motion jpeg AVI.

2022/02/01
* Correct Movie setting.
* Check next number of save-directory.
* Need to repair DAQ save function: SaveData & SaveTimestamps does not save 1st loop...

2022/02/02
* Correct capture setting.
* Delete app.Data and app.TimeStamos. These are temporal file for detecting trigger.
* But, FIFOBuffer can be used.
***



