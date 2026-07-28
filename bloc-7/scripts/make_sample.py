import pandas as pd
from sklearn.model_selection import train_test_split

df = pd.read_csv("data/creditcard.csv")
# stratify=df["Class"] forces the sample to keep the full dataset's ~0.17%
# fraud rate. A naive random draw does not: at that rate a plain sample can
# easily land with only a handful of frauds, or none at all, which would make
# any PR-AUC computed on it meaningless.
sample, _ = train_test_split(
    df, train_size=20000, stratify=df["Class"], random_state=42)
sample.to_csv("data/sample.csv", index=False)
print(sample["Class"].value_counts())
