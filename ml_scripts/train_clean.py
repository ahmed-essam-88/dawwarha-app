#!/usr/bin/env python3
"""Train the Dawwarha 0.9.0 scanner on freely usable images only.

Sources (all downloaded from Hugging Face mirrors of the published datasets):
  garythung/trashnet                    MIT
  shahzaibvohra/realwaste               CC BY 4.0
  viola77data/recycling-dataset         Apache-2.0

Nothing from the web-scraped Kaggle mirrors used for 0.8.0 is used here.
The held-out test split is evaluated with the new model and with the shipped
0.8.0 model, so the two numbers come from the same images.

Run: python3 ml_scripts/train_clean.py --out /tmp/run
"""
import argparse
import json
import os
import random
import time
import zipfile

import numpy as np
from PIL import Image

CLASSES = ['cardboard', 'glass', 'metal', 'paper', 'plastic', 'trash']

REALWASTE = {
    'Cardboard': 'cardboard',
    'Glass': 'glass',
    'Metal': 'metal',
    'Paper': 'paper',
    'Plastic': 'plastic',
    'Miscellaneous Trash': 'trash',
}

VIOLA = {
    'aluminium': 'metal',
    'cardboard': 'cardboard',
    'glass': 'glass',
    'paper': 'paper',
    'paper towel': 'paper',
    'hard plastic': 'plastic',
    'soft plastics': 'plastic',
    'polystyrene': 'plastic',
}

TRASHNET = {c: c for c in CLASSES}


def download(data_dir):
    from huggingface_hub import snapshot_download
    os.makedirs(data_dir, exist_ok=True)
    targets = [
        ('garythung/trashnet', 'trashnet', ['dataset-resized.zip']),
        ('shahzaibvohra/realwaste', 'realwaste', None),
        ('viola77data/recycling-dataset', 'viola', None),
    ]
    for repo, name, patterns in targets:
        dest = os.path.join(data_dir, name)
        print(f'download {repo} -> {dest}', flush=True)
        snapshot_download(repo_id=repo, repo_type='dataset', local_dir=dest,
                          allow_patterns=patterns, max_workers=16)
    zpath = os.path.join(data_dir, 'trashnet', 'dataset-resized.zip')
    out = os.path.join(data_dir, 'trashnet', 'resized')
    if os.path.isdir(out) and len(os.listdir(out)) >= len(CLASSES):
        return
    with zipfile.ZipFile(zpath) as z:
        z.extractall(out)
    print('trashnet extracted', flush=True)


def collect(data_dir):
    items = []
    root = os.path.join(data_dir, 'trashnet', 'resized')
    for base, _, files in os.walk(root) if os.path.isdir(root) else []:
        cls = os.path.basename(base)
        if cls not in TRASHNET:
            continue
        for f in files:
            if f.lower().endswith(('.jpg', '.jpeg', '.png')):
                items.append((os.path.join(base, f), TRASHNET[cls], 'trashnet'))

    root = os.path.join(data_dir, 'realwaste')
    for f in sorted(os.listdir(root)) if os.path.isdir(root) else []:
        if not f.lower().endswith(('.jpg', '.jpeg', '.png')):
            continue
        stem = f.rsplit('.', 1)[0]
        label = stem.rsplit('_', 1)[0]
        if label in REALWASTE:
            items.append((os.path.join(root, f), REALWASTE[label], 'realwaste'))

    root = os.path.join(data_dir, 'viola')
    for d in sorted(os.listdir(root)) if os.path.isdir(root) else []:
        full = os.path.join(root, d)
        if not os.path.isdir(full) or d not in VIOLA:
            continue
        for f in sorted(os.listdir(full)):
            if f.lower().endswith(('.jpg', '.jpeg', '.png')):
                items.append((os.path.join(full, f), VIOLA[d], 'viola'))
    return items


def dhash(path):
    try:
        with Image.open(path) as im:
            g = im.convert('L').resize((9, 8), Image.BILINEAR)
            px = list(g.getdata())
    except Exception:
        return None
    bits = 0
    for r in range(8):
        for c in range(8):
            bits = (bits << 1) | (1 if px[r * 9 + c] > px[r * 9 + c + 1] else 0)
    return '%016x' % bits


def dedupe(items, cache_path):
    cache = {}
    if os.path.exists(cache_path):
        cache = json.load(open(cache_path))
    out, seen, dropped = [], {}, 0
    for i, (path, cls, src) in enumerate(items):
        h = cache.get(path)
        if h is None:
            h = dhash(path)
            cache[path] = h
        if h is None:
            continue
        if h in seen:
            dropped += 1
            continue
        seen[h] = path
        out.append((path, cls, src))
        if i % 500 == 0:
            json.dump(cache, open(cache_path, 'w'))
    json.dump(cache, open(cache_path, 'w'))
    print(f'dedupe kept {len(out)} of {len(items)}, dropped {dropped}', flush=True)
    return out, dropped


def split(items, seed=42, val=0.12, test=0.18):
    rnd = random.Random(seed)
    per = {c: [] for c in CLASSES}
    for it in items:
        per[it[1]].append(it)
    tr, va, te = [], [], []
    for c in CLASSES:
        rows = per[c][:]
        rnd.shuffle(rows)
        n_te = int(len(rows) * test)
        n_va = int(len(rows) * val)
        te += rows[:n_te]
        va += rows[n_te:n_te + n_va]
        tr += rows[n_te + n_va:]
    return tr, va, te


def build(arch, weights=True):
    from torchvision import models
    import torch.nn as nn
    if arch == 'mobilenet_v3_large':
        w = models.MobileNet_V3_Large_Weights.IMAGENET1K_V2 if weights else None
        m = models.mobilenet_v3_large(weights=w)
        m.classifier[3] = nn.Linear(m.classifier[3].in_features, len(CLASSES))
    elif arch == 'efficientnet_b0':
        w = models.EfficientNet_B0_Weights.IMAGENET1K_V1 if weights else None
        m = models.efficientnet_b0(weights=w)
        m.classifier[1] = nn.Linear(m.classifier[1].in_features, len(CLASSES))
    else:
        raise SystemExit(f'unknown arch {arch}')
    return m


MEAN = [0.485, 0.456, 0.406]
STD = [0.229, 0.224, 0.225]


def transforms_for(size):
    from torchvision import transforms
    train_tf = transforms.Compose([
        transforms.RandomResizedCrop(size, scale=(0.55, 1.0), ratio=(0.75, 1.333)),
        transforms.RandomHorizontalFlip(),
        transforms.ColorJitter(brightness=0.3, contrast=0.3, saturation=0.3, hue=0.03),
        transforms.ToTensor(),
        transforms.Normalize(MEAN, STD),
        transforms.RandomErasing(p=0.25, scale=(0.02, 0.15)),
    ])
    eval_tf = transforms.Compose([transforms.Resize((size, size)), transforms.ToTensor(), transforms.Normalize(MEAN, STD)])
    return train_tf, eval_tf


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--data', default='/tmp/dawwarha-data')
    ap.add_argument('--out', default='/tmp/dawwarha-run')
    ap.add_argument('--arch', default='mobilenet_v3_large')
    ap.add_argument('--size', type=int, default=224)
    ap.add_argument('--epochs', type=int, default=12)
    ap.add_argument('--batch', type=int, default=64)
    ap.add_argument('--workers', type=int, default=4)
    ap.add_argument('--lr-head', type=float, default=2e-3)
    ap.add_argument('--lr-back', type=float, default=2e-4)
    ap.add_argument('--mixup', type=float, default=0.2)
    ap.add_argument('--threads', type=int, default=4)
    ap.add_argument('--old-model', default='source/assets/models/recyclenet-small.onnx')
    ap.add_argument('--no-download', action='store_true')
    ap.add_argument('--limit', type=int, default=0)
    args = ap.parse_args()

    import torch
    import torch.nn as nn
    import onnxruntime as ort
    from torch.utils.data import DataLoader
    from torch.utils.data import Dataset

    class TorchDS(Dataset):
        def __init__(self, items, tf):
            self.items, self.tf = items, tf

        def __len__(self):
            return len(self.items)

        def __getitem__(self, i):
            path, cls, _ = self.items[i]
            with Image.open(path) as im:
                x = self.tf(im.convert('RGB'))
            return x, CLASSES.index(cls)

    torch.set_num_threads(args.threads)
    os.makedirs(args.out, exist_ok=True)
    t_start = time.time()

    if not args.no_download:
        download(args.data)
    items = collect(args.data)
    if args.limit:
        keep = {}
        capped = []
        for it in items:
            keep[it[1]] = keep.get(it[1], 0) + 1
            if keep[it[1]] <= args.limit:
                capped.append(it)
        items = capped
    print('collected', len(items), flush=True)
    items, dropped = dedupe(items, os.path.join(args.out, 'hashes.json'))
    tr, va, te = split(items)

    manifest = {
        'sources': {
            'trashnet': {'licence': 'MIT', 'url': 'https://huggingface.co/datasets/garythung/trashnet'},
            'realwaste': {'licence': 'CC BY 4.0', 'url': 'https://huggingface.co/datasets/shahzaibvohra/realwaste'},
            'viola': {'licence': 'Apache-2.0', 'url': 'https://huggingface.co/datasets/viola77data/recycling-dataset'},
        },
        'classes': CLASSES,
        'total_after_dedupe': len(items),
        'duplicates_dropped': dropped,
        'per_class': {c: sum(1 for i in items if i[1] == c) for c in CLASSES},
        'per_source': {s: sum(1 for i in items if i[2] == s) for s in ('trashnet', 'realwaste', 'viola')},
        'train': len(tr), 'val': len(va), 'test': len(te),
        'test_per_class': {c: sum(1 for i in te if i[1] == c) for c in CLASSES},
        'split_seed': 42, 'val_frac': 0.12, 'test_frac': 0.18,
    }
    json.dump(manifest, open(os.path.join(args.out, 'dataset.json'), 'w'), indent=1)
    print(json.dumps(manifest['per_class']), flush=True)

    train_tf, eval_tf = transforms_for(args.size)
    va_dl = DataLoader(TorchDS(va, eval_tf), batch_size=args.batch, num_workers=args.workers)
    te_dl = DataLoader(TorchDS(te, eval_tf), batch_size=args.batch, num_workers=args.workers)

    model = build(args.arch)
    head = [p for n, p in model.named_parameters() if n.startswith('classifier')]
    head_ids = {id(p) for p in head}
    params = [
        {'params': [p for p in model.parameters() if id(p) not in head_ids], 'lr': args.lr_back},
        {'params': [p for p in model.parameters() if id(p) in head_ids], 'lr': args.lr_head},
    ]
    opt = torch.optim.AdamW(params, weight_decay=1e-4)
    counts = np.bincount([CLASSES.index(i[1]) for i in tr], minlength=len(CLASSES))
    weights = counts.sum() / (len(CLASSES) * counts)
    sample_w = np.array([weights[CLASSES.index(i[1])] for i in tr], dtype=np.float64)
    sample_w = sample_w / sample_w.sum()
    steps = max(1, len(tr) // args.batch)
    sched = torch.optim.lr_scheduler.OneCycleLR(opt, max_lr=[args.lr_back, args.lr_head],
                                                total_steps=args.epochs * steps, pct_start=0.25)
    lossf = nn.CrossEntropyLoss(label_smoothing=0.1)

    def evaluate(net, loader):
        net.eval()
        preds, ys = [], []
        with torch.no_grad():
            for x, y in loader:
                preds += net(x).argmax(1).tolist()
                ys += y.tolist()
        preds, ys = np.array(preds), np.array(ys)
        cm = np.zeros((len(CLASSES), len(CLASSES)), dtype=int)
        for t, p in zip(ys, preds):
            cm[t, p] += 1
        return float((preds == ys).mean()), cm

    def metrics(cm):
        rows = {}
        for i, c in enumerate(CLASSES):
            tp = int(cm[i, i])
            fp = int(cm[:, i].sum() - tp)
            fn = int(cm[i, :].sum() - tp)
            pr = tp / (tp + fp) if tp + fp else 0.0
            rc = tp / (tp + fn) if tp + fn else 0.0
            f1 = 2 * pr * rc / (pr + rc) if pr + rc else 0.0
            rows[c] = {'precision': round(pr, 4), 'recall': round(rc, 4), 'f1': round(f1, 4), 'support': int(cm[i, :].sum())}
        macro = {k: round(float(np.mean([rows[c][k] for c in CLASSES])), 4) for k in ('precision', 'recall', 'f1')}
        return rows, macro

    best = -1.0
    log = []
    for epoch in range(args.epochs):
        idx = np.random.default_rng(1000 + epoch).choice(len(tr), size=steps * args.batch, replace=True, p=sample_w)
        dl = DataLoader(TorchDS([tr[i] for i in idx], train_tf), batch_size=args.batch,
                        num_workers=args.workers, shuffle=False, drop_last=False)
        model.train()
        t0 = time.time()
        run = seen = correct = 0
        for x, y in dl:
            if args.mixup > 0 and torch.rand(1).item() < 0.5:
                lam = float(np.random.beta(args.mixup, args.mixup))
                perm = torch.randperm(x.size(0))
                x = lam * x + (1 - lam) * x[perm]
                out = model(x)
                loss = lam * lossf(out, y) + (1 - lam) * lossf(out, y[perm])
            else:
                out = model(x)
                loss = lossf(out, y)
            opt.zero_grad()
            loss.backward()
            opt.step()
            sched.step()
            run += float(loss.item()) * x.size(0)
            seen += x.size(0)
            correct += int((out.argmax(1) == y).sum().item())
        acc, cm = evaluate(model, va_dl)
        rows, macro = metrics(cm)
        print(f'epoch {epoch}: loss {run/seen:.3f} train_acc {correct/seen:.3f} val_acc {acc:.4f} '
              f'val_macroF1 {macro["f1"]:.4f} ({time.time()-t0:.0f}s)', flush=True)
        log.append({'epoch': epoch, 'train_loss': round(run / seen, 4), 'train_acc': round(correct / seen, 4),
                    'val_acc': round(acc, 4), 'val_macro_f1': macro['f1'], 'val_per_class': rows})
        json.dump(log, open(os.path.join(args.out, 'train_log.json'), 'w'), indent=1)
        if macro['f1'] > best:
            best = macro['f1']
            torch.save({'model': model.state_dict(), 'arch': args.arch, 'epoch': epoch}, os.path.join(args.out, 'best.pt'))
            print(f'  best so far, val macro F1 {best:.4f}', flush=True)

    ck = torch.load(os.path.join(args.out, 'best.pt'), map_location='cpu')
    model.load_state_dict(ck['model'])
    model.eval()
    acc, cm = evaluate(model, te_dl)
    rows, macro = metrics(cm)
    print('TEST acc', round(acc, 4), 'macro', macro, flush=True)

    import torch.nn as tnn
    L, Y = [], []
    with torch.no_grad():
        for x, y in DataLoader(TorchDS(va, eval_tf), batch_size=args.batch, num_workers=args.workers):
            L.append(model(x))
            Y.append(y)
    Lv, Yv = torch.cat(L), torch.cat(Y)
    T = torch.ones(1, requires_grad=True)
    lbfgs = torch.optim.LBFGS([T], lr=0.1, max_iter=50)
    nll = tnn.CrossEntropyLoss()

    def closure():
        lbfgs.zero_grad()
        loss = nll(Lv / T.clamp(min=0.05), Yv)
        loss.backward()
        return loss

    lbfgs.step(closure)
    temp = float(T.detach().clamp(min=0.05))
    pv = torch.softmax(Lv / temp, 1).numpy()
    yv = Yv.numpy()
    top = pv.max(1)
    ok = pv.argmax(1) == yv
    table = []
    for th in (0.40, 0.50, 0.55, 0.60, 0.65, 0.70, 0.75, 0.80):
        keep = top >= th
        table.append({'threshold': th, 'coverage': round(float(keep.mean()), 4),
                      'accuracy_on_answered': round(float(ok[keep].mean()), 4) if keep.any() else 0.0})

    old = {}
    try:
      if os.path.exists(args.old_model):
        old_sess = ort.InferenceSession(args.old_model, providers=['CPUExecutionProvider'])
        old_name = old_sess.get_inputs()[0].name
        preds, ys = [], []
        for x, y in DataLoader(TorchDS(te, eval_tf), batch_size=32, num_workers=args.workers):
            out = old_sess.run(None, {old_name: x.numpy()})[0]
            preds += np.argmax(out, 1).tolist()
            ys += y.tolist()
        preds, ys = np.array(preds), np.array(ys)
        cm_old = np.zeros((len(CLASSES), len(CLASSES)), dtype=int)
        for t, p in zip(ys, preds):
            cm_old[t, p] += 1
        rows_old, macro_old = metrics(cm_old)
        old = {'test_acc': round(float((preds == ys).mean()), 4), 'test_macro': macro_old,
               'test_per_class': rows_old, 'confusion_matrix': cm_old.tolist(),
               'model_sha256_prefix': '3bffb403', 'label': '0.8.0 shipped model'}
        print('OLD model on the same test split:', old['test_acc'], flush=True)
    except Exception as exc:
        old = {'error': f'{type(exc).__name__}: {exc}'}
        print('old model comparison failed:', old['error'], flush=True)

    results = {
        'arch': args.arch,
        'input_size': args.size,
        'epochs': args.epochs,
        'classes': CLASSES,
        'dataset': manifest,
        'train_log': log,
        'test_n': len(te),
        'test_acc': round(acc, 4),
        'test_macro': macro,
        'test_per_class': rows,
        'confusion_matrix': cm.tolist(),
        'best_epoch': ck['epoch'],
        'temperature': round(temp, 4),
        'threshold_table_val': table,
        'old_model_same_split': old,
        'wall_seconds': round(time.time() - t_start, 1),
    }
    json.dump(results, open(os.path.join(args.out, 'results.json'), 'w'), indent=1)

    try:
        onnx_path = os.path.join(args.out, 'dawwarha-scanner-0.9.0.onnx')
        torch.onnx.export(model, torch.randn(1, 3, args.size, args.size), onnx_path,
                          input_names=['image'], output_names=['logits'],
                          dynamic_axes={'image': {0: 'batch_size'}, 'logits': {0: 'batch_size'}},
                          opset_version=17, do_constant_folding=True, dynamo=False)
        sess = ort.InferenceSession(onnx_path, providers=['CPUExecutionProvider'])
        probe = np.random.rand(2, 3, args.size, args.size).astype(np.float32)
        a = sess.run(None, {'image': probe})[0]
        with torch.no_grad():
            b = model(torch.from_numpy(probe)).numpy()
        results['onnx'] = {'path': os.path.basename(onnx_path), 'size_bytes': os.path.getsize(onnx_path),
                           'max_abs_diff_vs_torch': float(np.abs(a - b).max())}
    except Exception as exc:
        results['onnx'] = {'error': f'{type(exc).__name__}: {exc}'}
    json.dump(results, open(os.path.join(args.out, 'results.json'), 'w'), indent=1)
    print('DONE', json.dumps({'test_acc': results['test_acc'], 'old': old.get('test_acc'),
                              'onnx': results.get('onnx')}), flush=True)


if __name__ == '__main__':
    main()
