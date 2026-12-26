#!/usr/bin/env python3
"""Train the دوّرها waste classifier (6 classes), resumable in short time slices.

Classes (fixed order, must match source/lib/services/waste_classifier.dart):
  cardboard, glass, metal, paper, plastic, trash

Data:
  /workspace/data/omast/<class>/   real photos, MIT  (omasteam/waste-garbage-management-dataset)
  /workspace/data/trashnet/dataset-resized/<class>/  studio photos, MIT (garythung/trashnet), train only

Usage: python3 train2.py --minutes 1.6   (repeat until it prints DONE)
"""
import argparse, json, os, random, time
import numpy as np
import torch
import torch.nn as nn
from torch.utils.data import Dataset, DataLoader, WeightedRandomSampler
from torchvision import models, transforms
from PIL import Image

CLASSES = ['cardboard', 'glass', 'metal', 'paper', 'plastic', 'trash']
OMAST = '/workspace/data/merged'
TRASHNET = '/workspace/data/none'
OUT = '/workspace/run'
CKPT = f'{OUT}/state.pt'


def collect(cap):
    per = {c: [] for c in CLASSES}
    for c in CLASSES:
        d = os.path.join(OMAST, c)
        fs = sorted(os.listdir(d))
        if cap and len(fs) > cap:
            random.Random(7).shuffle(fs)
            fs = fs[:cap]
        for f in sorted(fs):
            per[c].append((os.path.join(d, f), CLASSES.index(c)))
    tn = {c: [] for c in CLASSES}
    for c in CLASSES:
        d = os.path.join(TRASHNET, c)
        if os.path.isdir(d):
            for f in sorted(os.listdir(d)):
                tn[c].append((os.path.join(d, f), CLASSES.index(c)))
    return per, tn


def split(per, seed=42, val=0.12, test=0.18):
    rnd = random.Random(seed)
    tr, va, te = [], [], []
    for c in CLASSES:
        items = per[c][:]
        rnd.shuffle(items)
        n, n_te, n_va = len(items), int(len(items) * test), int(len(items) * val)
        te += items[:n_te]
        va += items[n_te:n_te + n_va]
        tr += items[n_te + n_va:]
    return tr, va, te


class WasteDS(Dataset):
    def __init__(self, items, tf):
        self.items, self.tf = items, tf

    def __len__(self):
        return len(self.items)

    def __getitem__(self, i):
        p, y = self.items[i]
        with Image.open(p) as im:
            x = self.tf(im.convert('RGB'))
        return x, y


MEAN = [0.485, 0.456, 0.406]
STD = [0.229, 0.224, 0.225]
train_tf = transforms.Compose([
    transforms.RandomResizedCrop(224, scale=(0.60, 1.0), ratio=(0.75, 1.333)),
    transforms.RandomHorizontalFlip(),
    transforms.ColorJitter(brightness=0.25, contrast=0.25, saturation=0.25),
    transforms.ToTensor(),
    transforms.Normalize(MEAN, STD),
    transforms.RandomErasing(p=0.2, scale=(0.02, 0.12)),
])
eval_tf = transforms.Compose([transforms.Resize((224, 224)), transforms.ToTensor(), transforms.Normalize(MEAN, STD)])


def build_model(arch):
    if arch == 'mobilenet_v3_small':
        m = models.mobilenet_v3_small(weights=models.MobileNet_V3_Small_Weights.IMAGENET1K_V1)
    elif arch == 'mobilenet_v3_large':
        m = models.mobilenet_v3_large(weights=models.MobileNet_V3_Large_Weights.IMAGENET1K_V1)
    else:
        raise SystemExit('unknown arch')
    m.classifier[3] = nn.Linear(m.classifier[3].in_features, len(CLASSES))
    return m


@torch.no_grad()
def evaluate(model, loader):
    model.eval()
    preds, ys = [], []
    for x, y in loader:
        preds += model(x).argmax(1).tolist()
        ys += y.tolist()
    preds, ys = np.array(preds), np.array(ys)
    cm = np.zeros((len(CLASSES), len(CLASSES)), dtype=int)
    for t, p in zip(ys, preds):
        cm[t, p] += 1
    return float((preds == ys).mean()), cm


def metrics_from_cm(cm):
    rows = {}
    for i, c in enumerate(CLASSES):
        tp = int(cm[i, i]); fp = int(cm[:, i].sum() - tp); fn = int(cm[i, :].sum() - tp)
        prec = tp / (tp + fp) if tp + fp else 0.0
        rec = tp / (tp + fn) if tp + fn else 0.0
        f1 = 2 * prec * rec / (prec + rec) if prec + rec else 0.0
        rows[c] = {'precision': round(prec, 4), 'recall': round(rec, 4), 'f1': round(f1, 4), 'support': int(cm[i, :].sum())}
    macro = {k: round(float(np.mean([rows[c][k] for c in CLASSES])), 4) for k in ('precision', 'recall', 'f1')}
    return rows, macro


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--arch', default='mobilenet_v3_small')
    ap.add_argument('--epochs', type=int, default=6)
    ap.add_argument('--batch', type=int, default=32)
    ap.add_argument('--lr-head', type=float, default=1e-3)
    ap.add_argument('--lr-back', type=float, default=1e-4)
    ap.add_argument('--cap', type=int, default=0)
    ap.add_argument('--minutes', type=float, default=1.6)
    ap.add_argument('--tag', default='v5')
    args = ap.parse_args()
    torch.set_num_threads(1)
    os.makedirs(OUT, exist_ok=True)
    deadline = time.time() + args.minutes * 60

    cache = f'{OUT}/files_cache.json'
    if os.path.exists(cache):
        d = json.load(open(cache)); tr, va, te = d['tr'], d['va'], d['te']
    else:
        per, tn = collect(args.cap)
        tr, va, te = split(per)
        for c in CLASSES:
            tr += tn[c]
        tr.sort()
        json.dump({'tr': tr, 'va': va, 'te': te}, open(cache, 'w'))

    if not os.path.exists(f'{OUT}/split.json'):
        json.dump({'train': len(tr), 'val': len(va), 'test': len(te),
                   'omast_used_per_class': {c: len(per[c]) for c in CLASSES},
                   'trashnet_per_class': {c: len(tn[c]) for c in CLASSES},
                   'test_per_class': {c: int(sum(1 for i in te if i[1] == CLASSES.index(c))) for c in CLASSES},
                   'split_seed': 42, 'val_frac': 0.12, 'test_frac': 0.18},
                  open(f'{OUT}/split.json', 'w'), indent=1)
        json.dump({'val': va, 'test': te}, open(f'{OUT}/splits_files.json', 'w'))

    va_dl = DataLoader(WasteDS(va, eval_tf), batch_size=64, num_workers=1)
    te_dl = DataLoader(WasteDS(te, eval_tf), batch_size=64, num_workers=1)

    model = build_model(args.arch)
    head_ids = {id(p) for p in model.classifier.parameters()}
    params = [{'params': [p for p in model.parameters() if id(p) not in head_ids], 'lr': args.lr_back},
              {'params': [p for p in model.parameters() if id(p) in head_ids], 'lr': args.lr_head}]
    opt = torch.optim.AdamW(params, weight_decay=1e-4)

    counts = np.bincount([y for _, y in tr], minlength=len(CLASSES))
    w = counts.sum() / (len(CLASSES) * counts)
    sample_w = [float(w[y]) for _, y in tr]
    steps_per_epoch = len(tr) // args.batch
    sched = torch.optim.lr_scheduler.OneCycleLR(
        opt, max_lr=[args.lr_back, args.lr_head], total_steps=args.epochs * steps_per_epoch, pct_start=0.25)
    lossf = nn.CrossEntropyLoss(label_smoothing=0.05)

    epoch, step, best, log = 0, 0, 0.0, []
    if os.path.exists(CKPT):
        st = torch.load(CKPT, map_location='cpu')
        model.load_state_dict(st['model']); opt.load_state_dict(st['opt']); sched.load_state_dict(st['sched'])
        epoch, step, best, log = st['epoch'], min(st['step'], len(tr) // args.batch), st['best'], st['log']
        print(f'resumed at epoch {epoch} step {step} best {best}', flush=True)

    def save():
        torch.save({'model': model.state_dict(), 'opt': opt.state_dict(), 'sched': sched.state_dict(),
                    'epoch': epoch, 'step': step, 'best': best, 'log': log, 'arch': args.arch}, CKPT)

    if epoch >= args.epochs:
        finalize(model, te_dl, args, log)
        return

    from torch.utils.data import Subset
    p_arr = np.array(sample_w, dtype=np.float64); p_arr = p_arr / p_arr.sum()
    while epoch < args.epochs:
        rng = np.random.default_rng(1000 + epoch)
        idx = rng.choice(len(tr), size=steps_per_epoch * args.batch, replace=True, p=p_arr)
        base = min(step, steps_per_epoch - 1)
        start = base * args.batch
        sub = Subset(WasteDS(tr, train_tf), idx[start:])
        tr_dl = DataLoader(sub, batch_size=args.batch, shuffle=False, num_workers=1, drop_last=False)
        model.train()
        t0 = time.time(); run = seen = correct = 0
        for j, (x, y) in enumerate(tr_dl):
            i = base + j
            opt.zero_grad()
            out = model(x)
            loss = lossf(out, y)
            loss.backward(); opt.step(); sched.step()
            run += loss.item() * x.size(0); seen += x.size(0); correct += (out.argmax(1) == y).sum().item()
            step = i + 1
            if i % 90 == 0:
                print(f'  ep{epoch} {i}/{steps_per_epoch} loss {run/max(seen,1):.3f} acc {correct/max(seen,1):.3f} {time.time()-t0:.0f}s', flush=True)
                save()
            if time.time() > deadline:
                save()
                print(f'PAUSED at epoch {epoch} step {step}/{steps_per_epoch}', flush=True)
                return
        acc, cm = evaluate(model, va_dl)
        rows, macro = metrics_from_cm(cm)
        print(f'epoch {epoch}: loss {run/seen:.3f} train_acc {correct/seen:.3f} val_acc {acc:.4f} val_macroF1 {macro["f1"]:.4f} ({time.time()-t0:.0f}s)', flush=True)
        log.append({'epoch': epoch, 'train_loss': round(run / seen, 4), 'train_acc': round(correct / seen, 4),
                    'val_acc': round(acc, 4), 'val_macro_f1': macro['f1'], 'val_per_class': rows})
        json.dump(log, open(f'{OUT}/train_log.json', 'w'), indent=1)
        if macro['f1'] > best:
            best = macro['f1']
            torch.save({'model': model.state_dict(), 'arch': args.arch, 'classes': CLASSES,
                        'val_acc': acc, 'val_macro_f1': macro['f1'], 'epoch': epoch}, f'{OUT}/best.pt')
            print(f'  saved best (macroF1 {best:.4f})', flush=True)
        epoch += 1; step = 0
        save()
    finalize(model, te_dl, args, log)


def finalize(model, te_dl, args, log):
    if os.path.exists(f'{OUT}/test_results.json'):
        print('DONE already', flush=True)
        return
    ck = torch.load(f'{OUT}/best.pt', map_location='cpu')
    model.load_state_dict(ck['model'])
    acc, cm = evaluate(model, te_dl)
    rows, macro = metrics_from_cm(cm)
    print('TEST acc', round(acc, 4), 'macro', macro, flush=True)
    print(cm.tolist(), flush=True)
    json.dump({'arch': args.arch, 'test_acc': round(acc, 4), 'test_macro': macro, 'test_per_class': rows,
               'confusion_matrix': cm.tolist(), 'classes': CLASSES, 'best_epoch': ck['epoch'],
               'val_acc': ck['val_acc'], 'val_macro_f1': ck['val_macro_f1']},
              open(f'{OUT}/test_results.json', 'w'), indent=1)
    model.eval()
    dummy = torch.randn(1, 3, 224, 224)
    path = f'{OUT}/dawwarha-classifier-{args.tag}.onnx'
    torch.onnx.export(model, dummy, path, input_names=['image'], output_names=['logits'],
                      dynamic_axes={'image': {0: 'batch_size'}, 'logits': {0: 'batch_size'}},
                      opset_version=17, do_constant_folding=True)
    import onnxruntime as ort
    s = ort.InferenceSession(path, providers=['CPUExecutionProvider'])
    x = np.random.rand(3, 3, 224, 224).astype(np.float32)
    a = s.run(None, {'image': x})[0]
    with torch.no_grad():
        b = model(torch.from_numpy(x)).numpy()
    diff = float(np.abs(a - b).max())
    print('onnx max abs diff', diff, 'size', os.path.getsize(path), flush=True)
    json.dump({'onnx_size_bytes': os.path.getsize(path), 'onnx_max_abs_diff': diff,
               'onnx_path': path, 'arch': args.arch},
              open(f'{OUT}/onnx_check.json', 'w'), indent=1)
    print('DONE', flush=True)


if __name__ == '__main__':
    main()
