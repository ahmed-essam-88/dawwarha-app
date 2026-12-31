# The 0.9.0 scanner: data, licences, training and measured results

## Why it was retrained

The 0.8.0 model was trained on 22,225 images, about 53% of them from Kaggle-derived mirrors of
web-scraped photos whose rights belong to the original photographers. This version uses only
datasets whose published licence allows redistribution. That drops the pool to 8,217 images after
deduplication, a third of the old one.

## Sources

| Source | Licence as published | URL | Images kept |
|---|---|---|---|
| TrashNet (Gary Thung, Mindy Yang) | MIT | https://huggingface.co/datasets/garythung/trashnet | 2,519 |
| RealWaste (UCI) | CC BY 4.0 | https://huggingface.co/datasets/shahzaibvohra/realwaste | 3,585 |
| Recycling dataset (viola77data) | Apache-2.0 | https://huggingface.co/datasets/viola77data/recycling-dataset | 2,113 |
| **Total after deduplication** | | | **8,217** |

Mapping to the app's six classes: TrashNet's six folders as they are; RealWaste Cardboard, Glass,
Metal, Paper, Plastic and Miscellaneous Trash, with Food Organics, Vegetation and Textile Trash
dropped because the app has no class for them; the recycling set's aluminium as metal, paper towel
as paper, hard plastic, soft plastics and polystyrene as plastic, and batteries, disposable plates
and takeaway cups dropped as either out of scope or ambiguous between paper and plastic.

Per class after deduplication: cardboard 1,127, glass 1,207, metal 1,457, paper 1,584,
plastic 2,210, trash 632.

Deduplication is a 64-bit difference hash over every candidate image; 134 duplicates were dropped
and the first source wins. TrashNet photos also appear inside RealWaste-style mirrors, so this
matters more than the number suggests.

## Training

- MobileNetV3-Large (torchvision, IMAGENET1K_V2 weights), 224x224, ImageNet mean/std, exactly the
  preprocessing `source/lib/services/waste_classifier.dart` does.
- Split 70/12/18 stratified by class, seed 42: 5,758 train, 983 validation, 1,476 test. The test
  split was not used for any decision.
- 16 epochs, AdamW, OneCycle (backbone 2e-4, head 2e-3), batch 64, class-balanced sampling,
  label smoothing 0.1, mixup 0.2 on half the batches, RandomResizedCrop(0.55-1.0), horizontal flip,
  colour jitter, random erasing. Best epoch by validation macro F1 was the last one.
- Trained on a GitHub Actions runner, about 86 minutes of wall time including the dataset download.
  The script is `ml_scripts/train_clean.py`; the workflow is `Train scanner`.

## Results on the held-out test split (1,476 images, never seen in training)

Overall accuracy **91.26%**, macro precision 0.9150, macro recall 0.9143, macro F1 0.9146.

| Class | Precision | Recall | F1 | Support |
|---|---|---|---|---|
| cardboard | 0.9082 | 0.9307 | 0.9193 | 202 |
| glass | 0.9349 | 0.9263 | 0.9306 | 217 |
| metal | 0.9125 | 0.9160 | 0.9143 | 262 |
| paper | 0.9190 | 0.9158 | 0.9174 | 285 |
| plastic | 0.8965 | 0.8942 | 0.8953 | 397 |
| trash | 0.9189 | 0.9027 | 0.9107 | 113 |

The confusion matrix shows where the errors are: plastic is read as metal (10), glass (9) and paper
(12); metal is read as plastic (17); paper is read as cardboard (7) and plastic (9). Every class is
above 89% F1, which the 0.8.0 model was not.

## The same test split, both models

| Model | Accuracy | Macro F1 |
|---|---|---|
| 0.9.0 (this model) | **91.26%** | 0.9146 |
| 0.8.0 shipped model | 75.88% | 0.7379 |

The 0.8.0 model's own reported figure was 90.62%, but that was measured on its own split of its own
22,225-image pool. On these clean, unseen images it scores 75.88%: it calls cardboard as paper
(114 of 202), paper as cardboard (114 of 285 in the other direction), and trash as metal or paper
(91 of 113 trash images). The 91.26% figure above and the 75.88% figure come from the identical
1,476 images, which is the comparison that means something.

## Calibration, and what the "not sure" threshold really does

Temperature scaling was fitted on the validation split: T = 0.6086. The 0.8.0 build reported a
temperature but did not apply it in the app, so its published coverage table did not describe what
the app actually did. Here the scale is folded into the exported ONNX graph as a final multiply, so
the softmax the app computes is the calibrated one.

Measured on validation after calibration:

| Threshold | Coverage | Accuracy on answered |
|---|---|---|
| 0.50 | 97.46% | 92.90% |
| 0.55 | 95.32% | 93.49% |
| 0.60 | 93.69% | 94.25% |
| 0.65 | 92.68% | 94.73% |
| 0.70 | 90.74% | 95.18% |
| 0.75 | 88.81% | 95.99% |
| 0.80 | 87.28% | 96.50% |

The app keeps `minConfidence = 0.60`: it answers about 94% of photos and is right about 94% of the
time on those.

## Model file

`source/assets/models/recyclenet-small.onnx`, 16,828,986 bytes, sha256
`13646d51ef5ba58129775145d7e8d6bfb1c0c30762406f5b347401eeb1dd70ff`.
Input `image` [batch, 3, 224, 224] float32, ImageNet mean/std, stretched resize. Output `logits`
[batch, 6], order cardboard, glass, metal, paper, plastic, trash. ONNX IR 8-compatible, opset 17,
verified against the PyTorch model: max absolute difference 4.9e-06.

## Limits, stated plainly

1. **No organic class, and the model can now be confidently wrong about it.** The four bundled test
   photos: plastic bottle → plastic 0.971 (right), glass bottle → glass 0.998 (right), newspaper →
   paper 0.995 (right), banana → paper 0.842 (wrong). The 0.8.0 model said "not sure" on the banana;
   this one does not. The app has no organic class and warns about it on the scanner screen, but a
   confident wrong answer on food waste is the worst failure this model has.
2. **No Egyptian household photos in training or in the test set.** RealWaste is a working waste
   facility in Australia, TrashNet is studio photos on white posterboard, the recycling set is mixed
   origin. The number is honest for those sources, not a promise about a kitchen in Alexandria.
3. TrashNet still supplies most of the cardboard and paper examples, so the studio look is
   over-represented for those two classes.
4. The model was not run on a phone. Inference on a real device, memory use with a 16.8 MB model, and
   speed are unverified.
5. The pretrained weights are torchvision's ImageNet-1k MobileNetV3-Large. The code is BSD-3-Clause;
   the weights are distributed for ImageNet training and are used here unchanged as a starting point.

## Reproducing

`Train scanner` in GitHub Actions with arch `mobilenet_v3_large`, 16 epochs, size 224. It downloads
the three datasets, dedupes, splits, trains, evaluates both models on the same test split, fits the
temperature, exports the ONNX and writes `results.json` with every number above. The artifact of the
run that produced this model is `dawwarha-scanner` on run 52979621613.
