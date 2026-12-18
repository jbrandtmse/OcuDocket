## Reset

To return OcuDocket to its just-installed state, run this in the repository's folder:

<!-- ci-run: reset -->
```sh
./reset.sh
```

A reset puts back the copy saved at the end of the install. It keeps the as-of date and clears everything done since: an account created after the install is gone, and so is every change made on the screen.

It restarts the container, waits until OcuDocket is healthy and prints one line. The screen is usable again within 60 seconds. For those seconds the screen shows the failure notice with "Try again".

If the reset cannot be done, for example because the volume is full, the script prints the reason and stops with exit code 1.
