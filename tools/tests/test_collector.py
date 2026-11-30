import sys,unittest
from datetime import date
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from collect_cinema import parse_widget,parse_schedule,parse_news,parse_imdb
class CollectorTests(unittest.TestCase):
 def test_syndicated_boxoffice_preserves_date_and_rounded_money(self):
  text="document.write('<td class=mojo_header>Weekend Box Office, Nov 20&ndash;22</td>');document.write('<tr><td class=mojo_row>1. Example</td><td class=mojo_row>$1.2 M</td></tr>');"
  result=parse_widget(text,date(2026,11,30));self.assertEqual(result[0]['gross_usd'],1200000);self.assertEqual(result[0]['event_date'],'2026-11-20')
 def test_invalid_source_is_not_fabricated(self):
  with self.assertRaises(ValueError):parse_widget('blocked',date.today())
  with self.assertRaises(ValueError):parse_imdb('<html/>','news',date.today())
 def test_schedule_retains_exact_release_dates(self):
  result=parse_schedule('<div class="schedcontent"><h4>December 4</h4><p><a href="/movie/">Actual title</a></p><h4>December 11</h4><p><a href="/later/">Later</a></p></div>',2026,date(2026,11,30))
  self.assertEqual([e['event_date'] for e in result],['2026-12-04','2026-12-11'])
 def test_news_keeps_attribution_without_copying_article_body(self):
  xml='<rss version="2.0"><channel><item><title>New film</title><link>https://example.com/article</link><pubDate>Sun, 29 Nov 2026 17:00:00 +0000</pubDate><description>Article body not copied</description></item></channel></rss>'
  e=parse_news(xml,date(2026,11,30))[0];self.assertEqual(e['source_url'],'https://example.com/article');self.assertNotIn('Article body',e['summary'])
if __name__=='__main__':unittest.main()
