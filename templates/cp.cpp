#include <bits/stdc++.h>
using namespace std;

// Type aliases
using ll = long long;

// Macros
#define all(x) (x).begin(), (x).end()
#define rall(x) (x).rbegin(), (x).rend()
#define sz(x) (int)(x).size()

vector<int> input_array(int n) {
  vector<int> a(n);
  for (int i = 0; i < n; i++) {
    cin >> a[i];
  }
  return a;
}

void solve() {}

int main() {
#ifdef LOCAL
  // Debug builds (<leader>dd) point CP_INPUT at input.txt so cin has something
  // to read while stepping. Normal builds never see this.
  if (const char *in = getenv("CP_INPUT")) {
    freopen(in, "r", stdin);
  }
#endif

  ios::sync_with_stdio(false);
  cin.tie(nullptr);

  int t = 1;
  cin >> t;
  while (t--) {
    solve();
  }

  return 0;
}
