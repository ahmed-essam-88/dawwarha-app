# The three-model consult for 0.8.0, and what we took from it

On 26 December 2026 the same brief went to Gemini (signed in), ChatGPT (free tier) and Muse
(the owner's account). The brief is `docs/brief-0.8.md`. This file records what each model
actually said and what was built as a result. It is a record, not a promise: the accuracy
figures in `classifier-0.8.0.md` are measured here, not quoted from a model.

## Gemini

- Datasets: RealWaste (it gave CC BY 4.0; the dataset's own page says CC BY-NC-SA 4.0 — see the
  licence note below), and an MIT-labelled 6-class Garbage Classification set.
- Imbalance: inverse-frequency weights computed on the training split only, rather than
  duplicating minority files on disk; train-only augmentation; re-fit temperature scaling on
  validation logits afterwards so the class weights do not distort the "not sure" cutoff.
- Pretrained models: rootstrap-org/waste-classifier (ResNet50, 224px, 89% after adding TACO),
  ysfad/mae-waste-classifier (ViT-Base, 93.27% on RealWaste's 9 classes, ~350 MB, too big to
  bundle), Darshan764/waste-classification-v2 (EfficientNetB0, no published figure).
- App: a crop/framing box and a two-candidate quick-pick on uncertain scans; an offline
  governorate filter when map tiles fail; signed arm64 APKs with checksums; keep the Google Maps
  re-read caveat documented. Do not add: backend or accounts, live video streaming, extra
  ONNX heads without data.

## ChatGPT

- Datasets: TACO (annotations CC BY 4.0, per-image licences, best public source of real
  backgrounds), ZeroWaste (CC BY-NC, industrial, skip), the 12-class Kaggle set, TrashNet.
  It is the model that flagged that a Kaggle database licence does not grant rights to the
  underlying photographs.
- Models: MobileNetV3-Large first for a mobile app, EfficientNet-B0 for accuracy, a YOLOv8n-cls
  ONNX baseline, MobileNetV3-Small as the size fallback; a 30-class EfficientNetB0 reporting
  87.3%; an MIT "LargeNet" 7-class CNN with no credible benchmark.
- Plan: transfer learning from ImageNet weights, a frozen independent test set, per-class
  precision/recall and a confusion matrix, and the blunt point that 90% on genuinely held-out
  household photographs is a target to investigate, not something to promise in advance.

## Muse

- Datasets: TrashNet (and it warned that TrashNet contains near-duplicates and three images
  filed under two labels), TACO, TrashNet++/WasteVision (CC BY 4.0), RealWaste (NC-SA),
  WaDaBa (licence unclear, skip). It also named the Kaggle scraped-image problem directly.
- Models: recyclenet-mobilenetv3 (what 0.7.0 shipped: 78.10% small / 83.11% large on TrashNet,
  and only 60.47% F1 on the trash class, which is the "not sure" flood in one number),
  trashnet-efficientnet-b0 (MIT, 93.16% on a stratified TrashNet split), a MobileNetV2 TrashNet
  classifier (MIT, ~90%), ResNet18 (~85%, 45 MB, skip for mobile), iany-waste-v1 (CC BY 4.0,
  MobileNetV2, 7 classes including organic).
- Training: report macro-F1 as the headline rather than accuracy; effective-number weighting
  (beta = 0.999) instead of raw inverse frequency; a balanced sampler or class-weighted loss,
  never both at full strength; deduplicate before splitting.
- App: a frame guide and a sharpness/brightness check before inference, a specific retake
  instruction on "not sure" instead of a generic one, the top two classes with the margin in
  words and one tap to confirm either, an opt-in "help us teach it" folder that keeps corrected
  photos for a future dataset, material-first map entry from the scanner result, and the
  calculator merged into the bag. Do not add: accounts or cloud sync, chat or marketplace,
  collector tracking, cash rewards, a seventh organic class, server-side inference.

## What was actually built

- Merged training set from five sources with a perceptual-hash dedupe across all of them
  (see `classifier-0.8.0.md`): 22,225 unique images, 7,906 duplicates removed.
- MobileNetV3-Small, 224x224, ImageNet mean/std to match the app's Dart preprocessing, balanced
  sampling per epoch (Muse's "equal exposure" without deleting data), label smoothing 0.05,
  OneCycle, 6 epochs, held-out test split never touched during training.
- Temperature scaling fitted on the validation split, and a published threshold table so the
  "not sure" cutoff is a measured choice rather than a guess.
- Report macro-F1 and per-class precision/recall with the confusion matrix, as all three asked.

## What was not built, and why

- A 50,000-image balanced set: not reachable from licensed public data. The smallest class
  (trash) has 1,493 unique images, so an exactly balanced set would be 8,958 — less data than
  the pool we have. Padding with duplicates or re-augmented copies would inflate the number and
  not the accuracy.
- The extra pretrained models: they are all TrashNet-shaped and inherit the same studio bias,
  and the ones with better reported numbers are 45-350 MB, which the app cannot carry.
- The scanner UI changes Muse and Gemini proposed (frame guide, top-two with margin, retake
  instruction, "help us teach it" folder): they are the right next step and they need a device
  to test on, so they are listed in the 0.8.0 notes rather than half-built here.
