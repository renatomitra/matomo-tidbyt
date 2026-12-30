# Matomo Visitors

Shows today's visitors for the websites in your [Matomo](https://matomo.org) account. Each website gets its own screen with today's count, yesterday's count and the last 7 days as a chart (today is the bright bar).

![Preview](matomovisitors.webp)

## Setup

1. **Matomo address:** the address of your Matomo, e.g. `https://matomo.example.com`. It has to be reachable from the server that runs the app.
2. **Matomo token:** in Matomo, go to Settings > Personal > Security and create an auth token. Use a Matomo user that only has view access to the websites you want to show.
3. **Websites:** once connected, every website the token can see appears as a switch. Turn on the ones you want. On the original Tidbyt service, enter the website IDs instead, e.g. `1,3`.

## Good to know

- Up to 5 websites are shown in one go, 3 seconds each. With more websites, the app rotates through them in groups of 5.
- Numbers are cached for 5 minutes. How fresh they are also depends on how often your Matomo archives its reports.
- "Hide likely bots" only counts visits with a measurable duration. This also hides real people who look at a single page.
