import React, { useEffect, useRef, useState } from 'react';
import contactPagePublicService, {
  DEFAULT_SETTINGS,
  type ContactPageSettings,
} from '../services/contactPageService';
import { staticPagesService } from '../services/staticPagesService';
import type { StaticPage } from '../types/staticPages';
import styles from './HowWeWorkPage.module.css';

const HowWeWorkPage: React.FC = () => {
  const contentRef = useRef<HTMLDivElement>(null);
  const [page, setPage] = useState<StaticPage | null>(null);
  const [contactSettings, setContactSettings] = useState<ContactPageSettings>(DEFAULT_SETTINGS);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let cancelled = false;

    contactPagePublicService.getSettings().then((settings) => {
      if (!cancelled) setContactSettings(settings);
    });

    return () => {
      cancelled = true;
    };
  }, []);

  useEffect(() => {
    let cancelled = false;

    const fetchPage = async () => {
      try {
        const data = await staticPagesService.getHowWeWork();
        if (cancelled) return;

        if (data) {
          setPage(data);
          setError(null);
          document.title = data.meta_title || data.title;

          if (data.meta_description) {
            let description = document.querySelector<HTMLMetaElement>('meta[name="description"]');
            if (!description) {
              description = document.createElement('meta');
              description.name = 'description';
              document.head.appendChild(description);
            }
            description.content = data.meta_description;
          }
        } else {
          setError('How We Work content is not available.');
        }
      } catch (fetchError) {
        if (cancelled) return;
        console.error('Error loading How We Work page:', fetchError);
        setError('Failed to load How We Work. Please try again later.');
      } finally {
        if (!cancelled) setLoading(false);
      }
    };

    fetchPage();
    return () => {
      cancelled = true;
    };
  }, []);

  useEffect(() => {
    const actionLinks = contentRef.current?.querySelectorAll<HTMLAnchorElement>(
      '.hww-action-links a'
    );

    actionLinks?.forEach((link) => {
      const label = link.textContent?.replace(/\s+/g, ' ').trim().toLowerCase();
      const whatsappNumber = contactSettings.whatsapp_number.replace(/\D/g, '');

      if (label === 'email us' && contactSettings.email_address.trim()) {
        link.href = `mailto:${contactSettings.email_address.trim()}`;
      } else if (label === 'message us on whatsapp' && whatsappNumber) {
        link.href = `https://wa.me/${whatsappNumber}`;
        link.target = '_blank';
        link.rel = 'noopener noreferrer';
      }
    });
  }, [page, contactSettings]);

  if (loading) {
    return (
      <div className={styles.statePage}>
        <p>Loading How We Work...</p>
      </div>
    );
  }

  if (error || !page) {
    return (
      <div className={styles.statePage} role="alert">
        <h1>Unable to Load How We Work</h1>
        <p>{error || 'Content is not available at this time.'}</p>
      </div>
    );
  }

  return (
    <div
      ref={contentRef}
      className={styles.page}
      dangerouslySetInnerHTML={{ __html: page.content }}
    />
  );
};

export default HowWeWorkPage;
