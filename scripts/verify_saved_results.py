"""Verify aggregate metrics against archived original experiment CSVs (no inference)."""
import csv
import math
import statistics
from pathlib import Path
from collections import defaultdict

ROOT = Path(__file__).resolve().parents[1] / 'results' / 'original'
A = ROOT / 'study_1_sensor_placement' / 'results' / 'summary'
B = ROOT / 'study_2_cross_dataset' / 'results' / 'REPORT_PER_IL_PROFESSORE' / 'dati'


def read(path):
    with path.open(encoding='utf-8-sig', newline='') as stream:
        return list(csv.DictReader(stream))


def equal(actual, expected):
    assert math.isclose(actual, float(expected), rel_tol=1e-9, abs_tol=1e-12), (actual, expected)


def main():
    position = read(A / 'configuration_metrics.csv')
    rows = read(A / 'OOF_subject_metrics.csv')
    folds = read(A / 'fold_metrics.csv')
    assert (len(position), len(rows), len(folds)) == (51, 459, 255)
    groups = defaultdict(list)
    for row in rows:
        groups[row['networkName'], row['configuration']].append(row)
    assert len(groups) == 51
    for row in position:
        group = groups[row['network'], row['configuration']]
        assert len(group) == len({x['subject'] for x in group}) == 9
        values = [float(x['uniqueSampleCorr']) for x in group]
        equal(statistics.mean(values), row['uniqueSampleCorr_subjectMean'])
        equal(statistics.stdev(values), row['uniqueSampleCorr_subjectSD'])
    general = read(B / 'subject_metrics_all_folds.csv')
    summary = read(B / 'summary_all_metrics.csv')
    assert len(general) == 357
    assert len(read(B / 'subjects_all_metrics.csv')) == 117
    for network in ('RNN1', 'RNN2', 'RNN3'):
        ce = [x for x in general if x['dataset'] == 'CEBS' and x.get('networkName', x.get('network')) == network]
        assert len(ce) == 100
        for metric in ('uniqueSampleCorr', 'hrMaeBpm', 'F1_50ms'):
            subjects = defaultdict(list)
            for row in ce:
                subjects[row['subject']].append(float(row[metric]))
            assert len(subjects) == 20 and all(len(v) == 5 for v in subjects.values())
            means = [statistics.mean(v) for v in subjects.values()]
            expected = next(x for x in summary if x['network'] == network and x['dataset'] == 'CEBS' and x['metric'] == metric)
            equal(statistics.mean(means), expected['mean'])
            equal(statistics.stdev(means), expected['subjectSD'])
    print('PASS: 51 position correlation summaries; 9 CEBS metric summaries; row counts and participant aggregation.')


if __name__ == '__main__':
    main()
