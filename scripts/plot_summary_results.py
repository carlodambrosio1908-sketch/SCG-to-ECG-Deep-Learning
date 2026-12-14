"""Regenerate thesis-derived summary figures; no model training is performed."""
import csv
from pathlib import Path
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parents[1]
RESULTS = ROOT / 'results'
FIGURES = RESULTS / 'figures'
NETWORKS = ['RNN1', 'RNN2', 'RNN3']


def read_csv(name):
    with (RESULTS / name).open(newline='', encoding='utf-8') as file:
        return list(csv.DictReader(file))


def save(fig, name):
    fig.savefig(FIGURES / name, dpi=180, bbox_inches='tight', facecolor='white')
    plt.close(fig)


def main():
    FIGURES.mkdir(parents=True, exist_ok=True)
    position = read_csv('position_correlation.csv')
    lookup = {(row['network'], row['input']): float(row['pearson_r_mean']) for row in position}
    # Display all 48 individual sensor/network results in a single heat map.
    data = [[lookup[(net, f'ACC{i:02}')] for i in range(1, 17)] for net in NETWORKS]
    fig, ax = plt.subplots(figsize=(12, 3.2), layout='constrained')
    image = ax.imshow(data, vmin=0, vmax=.7, aspect='auto')
    ax.set_xticks(range(16), [f'{i:02}' for i in range(1,17)])
    ax.set_yticks(range(3), NETWORKS)
    ax.set_xlabel('Accelerometer index (ACC)')
    ax.set_title('Study I | Sensor placement and waveform agreement')
    for i, row in enumerate(data):
        for j, value in enumerate(row):
            ax.text(j, i, f'{value:.2f}', ha='center', va='center', fontsize=9,
                    color='white' if value < .36 else 'black')
    fig.colorbar(image, ax=ax, label='Mean Pearson r (n = 9)')
    save(fig, 'sensor_placement.png')

    external = {r['network']: r for r in read_csv('generalization_summary.csv') if r['domain']=='CEBS'}
    vals = [float(external[n]['hr_mae_mean_bpm']) for n in NETWORKS]
    low = [float(external[n]['hr_mae_ci95_low_bpm']) for n in NETWORKS]
    high = [float(external[n]['hr_mae_ci95_high_bpm']) for n in NETWORKS]
    fig, ax = plt.subplots(figsize=(7, 4), layout='constrained')
    ax.errorbar(NETWORKS, vals, yerr=[[v-l for v,l in zip(vals,low)], [h-v for h,v in zip(high,vals)]], fmt='o', capsize=6)
    ax.set_ylim(0, 15)
    for i,v in enumerate(vals): ax.annotate(f'{v:.2f}', (i,v), xytext=(12,0), textcoords='offset points', va='center')
    ax.set_ylabel('Heart-rate MAE (bpm)')
    ax.set_title('Study II | External CEBS heart-rate error')
    ax.set_xlabel('Participant means with 95% bootstrap CIs (n = 20)')
    ax.grid(axis='y', alpha=.25)
    save(fig, 'external_hr_mae.png')

    vals = [float(external[n]['pearson_r_mean']) for n in NETWORKS]
    sd = [float(external[n]['pearson_r_sd']) for n in NETWORKS]
    fig, ax = plt.subplots(figsize=(7,4), layout='constrained')
    ax.errorbar(NETWORKS, vals, yerr=sd, fmt='o', capsize=6)
    ax.axhline(0, linewidth=.8, linestyle='--')
    ax.set_ylim(-.3,.8)
    for i,v in enumerate(vals): ax.annotate(f'{v:.3f}', (i,v), xytext=(12,0), textcoords='offset points', va='center')
    ax.set_ylabel('Pearson correlation (r)')
    ax.set_title('Study II | External CEBS waveform agreement')
    ax.set_xlabel('Participant means ± sample SD (n = 20)')
    ax.grid(axis='y',alpha=.25)
    save(fig, 'external_correlation.png')


if __name__ == '__main__':
    main()
