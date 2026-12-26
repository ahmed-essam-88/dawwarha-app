# The 0.8.0 classifier: data, licences, training and measured results

## Sources and what each contributed

| Source | Licence as published | Used | Images kept after dedupe |
|---|---|---|---|
| omasteam/waste-garbage-management-dataset (HuggingFace mirror of the Kaggle 10-class set) | MIT on the mirror; the underlying Kaggle set is web-scraped and its author states the images belong to their photographers | 6 of 10 classes | 11,889 |
| shahzaibvohra/realwaste (HuggingFace mirror of RealWaste) | CC BY-NC-SA 4.0 (the mirror's card says cc-by-4.0; the dataset's own page says NC-SA) | 6 of 9 classes | 3,584 |
| garythung/trashnet | MIT, citation requested | 6 classes, training only | 1,093 |
| khoaliamle/Garbage_Classification_YOLO | MIT | 6 of 10 classes | 3,564 |
| viola77data/recycling-dataset | Apache-2.0 | 7 of 11 classes | 2,095 |
| **Total** | | | **22,225** |

### Mapping to the app's six classes
- cardboard: Cardboard, cardboard
- glass: Glass, glass
- metal: Metal, metal, aluminium
- paper: Paper, paper, paper towel
- plastic: Plastic, plastic, hard plastic, soft plastics, polystyrene
- trash: Trash, trash, Miscellaneous Trash

### Dropped, with the reason
- Food Organics (411) and Vegetation (436) from RealWaste: the app has no organic class. Relabelling
  them as trash would teach the model to call a banana peel "trash" with confidence.
- Textile Trash (318) from RealWaste, Clothes and Shoes from the Kaggle mirrors, Battery: no app class.
- Disposable plates and takeaway cups from the recycling set: ambiguous between paper and plastic.
- Paper towel was kept as paper (it is the same material stream even though it is not recyclable).

### Licence caveat, stated plainly
Roughly 53% of the pool comes from Kaggle-derived mirrors. Those images are web-scraped and their
rights belong to the original photographers; the MIT label on a mirror does not transfer those
rights. RealWaste is CC BY-NC-SA 4.0, so its share-alike terms apply to derived material. The app
is free and non-commercial, which satisfies the NC part, but anyone reusing this model commercially
should retrain on the clean subset (TrashNet MIT + viola77 Apache-2.0, about 3,200 images).

## Deduplication
A 64-bit difference hash (dHash) was computed for every candidate image and duplicates were dropped
across sources, first source wins. 30,131 files hashed, 7,906 duplicates removed. This matters:
1,434 of TrashNet's 2,527 studio photos are already inside the Kaggle sets, and leaving them in
would have put the same photo on both sides of the train/test line.

## Training
- MobileNetV3-Small, ImageNet-pretrained, 6-class head, 224x224, ImageNet mean/std (matching
  `source/lib/services/waste_classifier.dart`).
- Augmentation: RandomResizedCrop(0.60-1.0), horizontal flip, mild colour jitter, RandomErasing.
  Evaluation resizes to 224x224 with no crop, exactly as the app does.
- Balanced sampling: every epoch draws an equal number of images per class, so the paper-heavy
  pool does not swamp metal or trash.
- AdamW, OneCycle, head lr 1e-3 / backbone 1e-4, batch 32, label smoothing 0.05, 6 epochs.
- Split: 70% train, 12% validation, 18% test, stratified, fixed seed 42. The test split was not
  used for any decision.

## Measured results on the held-out test split (3,997 images, never seen in training)

Overall accuracy **90.62%**, macro precision 0.8835, macro recall 0.8997, macro F1 0.8908.

| Class | Precision | Recall | F1 | Support |
|---|---|---|---|---|
| cardboard | 0.9144 | 0.9091 | 0.9117 | 693 |
| glass | 0.9398 | 0.9118 | 0.9256 | 771 |
| metal | 0.8311 | 0.8873 | 0.8583 | 355 |
| paper | 0.9660 | 0.9540 | 0.9600 | 1,131 |
| plastic | 0.7820 | 0.8410 | 0.8100 | 779 |
| trash | 0.8780 | 0.8960 | 0.8870 | 268 |

Weak spots: plastic is the lowest (mixed up with paper and glass), and metal precision suffers
because cans and glass bottles look alike. Those two are the honest limits of this model.

## The "not sure" threshold
Temperature scaling fitted on the validation split (T = 0.79), then measured:

| Threshold | Coverage | Accuracy on answered |
|---|---|---|
| 0.40 | 98.8% | 91.7% |
| 0.50 | 96.3% | 92.8% |
| 0.55 | 94.4% | 93.7% |
| 0.60 | 92.7% | 94.3% |
| 0.65 | 91.0% | 94.9% |
| 0.70 | 89.2% | 95.2% |
| 0.75 | 86.7% | 96.0% |
| 0.80 | 83.9% | 96.8% |

The app keeps 0.60: it answers about 93% of photos and is right about 94% of the time on those.

## Model file
`source/assets/models/recyclenet-small.onnx`, 6,105,656 bytes, sha256
`3bffb403a04b867fabceb7c884a7e484cf5cb5978d1c4c694209723d5cb47c0a`. Input `image`
[batch,3,224,224], output `logits` [batch,6], opset 17. Verified against the PyTorch model on the
same input: max absolute difference 6.7e-06.

## Reproducing
The training scripts are in `ml_scripts/`: `merge.py` (hash + dedupe), `train2.py` (resumable
training), `finalize.py` (test evaluation, temperature fit, ONNX export). They expect the five
source folders on disk; the source URLs are in the table above.
