#!/usr/bin/env python3
"""Evaluate the trained model on the held-out test split, calibrate the 'not sure'
threshold on validation, and export ONNX."""
import json, os, time
import numpy as np
import torch, torch.nn as nn
from torch.utils.data import Dataset, DataLoader
from torchvision import models, transforms
from PIL import Image

CLASSES = ['cardboard', 'glass', 'metal', 'paper', 'plastic', 'trash']
OUT = '/workspace/run'
MEAN = [0.485, 0.456, 0.406]; STD = [0.229, 0.224, 0.225]
eval_tf = transforms.Compose([transforms.Resize((224, 224)), transforms.ToTensor(), transforms.Normalize(MEAN, STD)])


class DS(Dataset):
    def __init__(self, items):
        self.items = items

    def __len__(self):
        return len(self.items)

    def __getitem__(self, i):
        p, y = self.items[i]
        with Image.open(p) as im:
            return eval_tf(im.convert('RGB')), y


def build(arch):
    m = models.mobilenet_v3_small(weights=None) if arch == 'mobilenet_v3_small' else models.mobilenet_v3_large(weights=None)
    m.classifier[3] = nn.Linear(m.classifier[3].in_features, len(CLASSES))
    return m


@torch.no_grad()
def logits_of(model, loader):
    L, Y = [], []
    for x, y in loader:
        L.append(model(x)); Y.append(y)
    return torch.cat(L), torch.cat(Y)


def main():
    t0 = time.time()
    ck = torch.load(f'{OUT}/best.pt', map_location='cpu')
    model = build(ck['arch']); model.load_state_dict(ck['model']); model.eval()
    d = json.load(open(f'{OUT}/splits_files.json'))
    va = [(p, y) for p, y in d['val']]
    te = [(p, y) for p, y in d['test']]
    print(f'val {len(va)} test {len(te)}', flush=True)

    te_dl = DataLoader(DS(te), batch_size=64, num_workers=1)
    L, Y = logits_of(model, te_dl)
    probs = torch.softmax(L, 1).numpy(); y = Y.numpy(); pred = probs.argmax(1)
    acc = float((pred == y).mean())
    cm = np.zeros((6, 6), dtype=int)
    for t, p in zip(y, pred):
        cm[t, p] += 1
    rows = {}
    for i, c in enumerate(CLASSES):
        tp = cm[i, i]; fp = cm[:, i].sum() - tp; fn = cm[i, :].sum() - tp
        pr = tp / (tp + fp) if tp + fp else 0.0; rc = tp / (tp + fn) if tp + fn else 0.0
        f1 = 2 * pr * rc / (pr + rc) if pr + rc else 0.0
        rows[c] = {'precision': round(float(pr), 4), 'recall': round(float(rc), 4),
                   'f1': round(float(f1), 4), 'support': int(cm[i, :].sum())}
    macro = {k: round(float(np.mean([rows[c][k] for c in CLASSES])), 4) for k in ('precision', 'recall', 'f1')}
    print('TEST acc', round(acc, 4), 'macro', macro, flush=True)
    print('confusion', cm.tolist(), flush=True)

    # temperature scaling on validation, then coverage/accuracy at thresholds
    va_dl = DataLoader(DS(va), batch_size=64, num_workers=1)
    Lv, Yv = logits_of(model, va_dl)
    T = torch.ones(1, requires_grad=True)
    opt = torch.optim.LBFGS([T], lr=0.1, max_iter=50)
    nll = nn.CrossEntropyLoss()

    def closure():
        opt.zero_grad(); loss = nll(Lv / T.clamp(min=0.05), Yv); loss.backward(); return loss
    opt.step(closure)
    Tval = float(T.detach().clamp(min=0.05))
    print('temperature', round(Tval, 3), flush=True)
    pv = torch.softmax(Lv / Tval, 1).numpy(); yv = Yv.numpy()
    top = pv.max(1); correct = (pv.argmax(1) == yv)
    table = []
    for th in [0.4, 0.5, 0.55, 0.6, 0.65, 0.7, 0.75, 0.8]:
        keep = top >= th
        cov = float(keep.mean()); a = float(correct[keep].mean()) if keep.any() else 0.0
        table.append({'threshold': th, 'coverage': round(cov, 4), 'accuracy_on_answered': round(a, 4)})
        print(f'  th {th}: coverage {cov:.3f} accuracy_on_answered {a:.4f}', flush=True)

    res = {'arch': ck['arch'], 'test_acc': round(acc, 4), 'test_macro': macro, 'test_per_class': rows,
           'confusion_matrix': cm.tolist(), 'classes': CLASSES, 'best_epoch': ck['epoch'],
           'val_acc': ck['val_acc'], 'val_macro_f1': ck['val_macro_f1'],
           'temperature': round(Tval, 4), 'threshold_table_val': table,
           'test_n': len(te), 'val_n': len(va)}
    json.dump(res, open(f'{OUT}/test_results.json', 'w'), indent=1)

    dummy = torch.randn(1, 3, 224, 224)
    path = f'{OUT}/dawwarha-classifier-v7.onnx'
    torch.onnx.export(model, dummy, path, input_names=['image'], output_names=['logits'],
                      dynamic_axes={'image': {0: 'batch_size'}, 'logits': {0: 'batch_size'}},
                      opset_version=17, do_constant_folding=True)
    import onnxruntime as ort
    s = ort.InferenceSession(path, providers=['CPUExecutionProvider'])
    x = np.random.rand(2, 3, 224, 224).astype(np.float32)
    a = s.run(None, {'image': x})[0]
    with torch.no_grad():
        b = model(torch.from_numpy(x)).numpy()
    diff = float(np.abs(a - b).max())
    size = os.path.getsize(path)
    print('onnx diff', diff, 'size', size, flush=True)
    json.dump({'onnx_size_bytes': size, 'onnx_max_abs_diff': diff, 'onnx_path': path},
              open(f'{OUT}/onnx_check.json', 'w'), indent=1)
    print('DONE', round(time.time() - t0, 1), 's', flush=True)


if __name__ == '__main__':
    main()
