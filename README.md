# matomo-tidbyt

Matomo App for Tidbyt

**Matomo Visitors** shows today's visitors for the websites in your [Matomo](https://matomo.org) account on a Tidbyt or Tronbyt display. Each website gets its own screen with today's count, yesterday's count and a 7-day chart.

![Rendered preview with sample data](images/preview.webp)

The app is in [`apps/matomovisitors`](apps/matomovisitors), the folder layout used by the [Tidbyt](https://github.com/tidbyt/community) and [Tronbyt](https://github.com/tronbyt/apps) app repositories. Its [README](apps/matomovisitors/README.md) explains the settings.

## Preview

Install [Pixlet](https://github.com/tidbyt/pixlet), then run:

```sh
pixlet serve apps/matomovisitors/matomo_visitors.star
```

Open http://localhost:8080. Without a Matomo address and token, the app shows sample data.

## Send it to your own Tidbyt

You need a Matomo token with view access, the Matomo IDs of your websites, and the device ID and API key from the Tidbyt mobile app (device settings > Get API key).

```sh
pixlet render apps/matomovisitors/matomo_visitors.star \
  url=https://matomo.example.com token=YOUR_MATOMO_TOKEN site_ids=1,3 \
  -o matomo.webp

pixlet push --api-token YOUR_TIDBYT_API_KEY --installation-id matomo \
  YOUR_DEVICE_ID matomo.webp
```

This sends the current numbers once. Run both commands on a schedule to keep the display up to date.

Never commit tokens or API keys to this repository.

## License

[MIT](LICENSE)
