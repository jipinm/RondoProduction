// filepath: e:\RondoSportsAdminCopilot\src\pages\Content.tsx
import React, { useState, useEffect, useRef } from 'react';
import { useSearchParams } from 'react-router-dom';
import { File, Edit, Save, Image, AlertCircle, Loader, Phone } from 'lucide-react';
import DOMPurify from 'dompurify';
import RichTextEditor from '../components/RichTextEditor';
import { BannerList } from '../components/banners';
import { BannerImageUpload } from '../components/banners/BannerImageUpload';
import WhyRondoManager from '../components/WhyRondoManager';
import ContactPageManager from '../components/ContactPageManager';
import staticPagesService, { type StaticPage } from '../services/staticPagesService';
import styles from './Content.module.css';
import howWeWorkStyles from '../../../frontend/src/pages/HowWeWorkPage.module.css';

// Utility function to sanitize HTML content
const sanitizeHtml = (html: string): string => {
  return DOMPurify.sanitize(html);
};

const HowWeWorkVisualEditor: React.FC<{
  content: string;
  onChange: (content: string) => void;
}> = ({ content, onChange }) => {
  const editorRef = useRef<HTMLDivElement>(null);
  const lastContent = useRef<string | null>(null);

  useEffect(() => {
    if (editorRef.current && content !== lastContent.current) {
      editorRef.current.innerHTML = content;
      lastContent.current = content;
    }
  }, [content]);

  return (
    <div className={`${styles.hwwEditorCanvas} ${howWeWorkStyles.page}`}>
      <div
        ref={editorRef}
        className={styles.hwwEditableContent}
        contentEditable
        suppressContentEditableWarning
        role="textbox"
        aria-label="How We Work visual editor"
        aria-multiline="true"
        onInput={(event) => {
          lastContent.current = event.currentTarget.innerHTML;
          onChange(event.currentTarget.innerHTML);
        }}
        onClick={(event) => {
          if (event.target instanceof Element && event.target.closest('a')) {
            event.preventDefault();
          }
        }}
      />
    </div>
  );
};

const Content: React.FC = () => {
  const [searchParams] = useSearchParams();
  const initialTab = (searchParams.get('tab') as 'pages' | 'banners' | 'whyrondo' | 'contact') || 'pages';
  const [activeTab, setActiveTab] = useState<'pages' | 'banners' | 'whyrondo' | 'contact'>(initialTab);
  const [selectedPage, setSelectedPage] = useState<'terms' | 'privacy' | 'about' | 'faq' | 'how-we-work'>('terms');
  const [isEditing, setIsEditing] = useState(false);
  const [staticPages, setStaticPages] = useState<StaticPage[]>([]);
  const [currentPage, setCurrentPage] = useState<StaticPage | null>(null);
  const [currentContent, setCurrentContent] = useState('');
  const [howWeWorkEditorMode, setHowWeWorkEditorMode] = useState<'visual' | 'html'>('visual');
  const [loading, setLoading] = useState(false);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);

  // About Us image upload state
  const [aboutImageFile, setAboutImageFile] = useState<File | null>(null);
  const [aboutImageUploading, setAboutImageUploading] = useState(false);
  const [aboutImageError, setAboutImageError] = useState<string | null>(null);
  const [aboutImageSuccess, setAboutImageSuccess] = useState<string | null>(null);

  // Load static pages on component mount
  useEffect(() => {
    if (activeTab === 'pages') {
      loadStaticPages();
    }
  }, [activeTab]);

  // Load selected page content when selectedPage changes
  useEffect(() => {
    if (staticPages.length > 0) {
      const page = staticPages.find(p => p.page_key === selectedPage);
      if (page) {
        setCurrentPage(page);
        // Set content as HTML for preview mode
        setCurrentContent(page.content);
        // Reset editing mode when changing pages
        setIsEditing(false);
      }
    }
  }, [selectedPage, staticPages]);

  // Load static pages from API
  const loadStaticPages = async () => {
    setLoading(true);
    setError(null);

    try {
      const result = await staticPagesService.getAllPages();

      if (result.success && result.data) {
        setStaticPages(Array.isArray(result.data) ? result.data : [result.data]);
      } else {
        setError(result.error || 'Failed to load static pages');
      }
    } catch (err) {
      setError('Failed to load static pages');
      console.error('Error loading static pages:', err);
    } finally {
      setLoading(false);
    }
  };

  const handleTabChange = (tab: 'pages' | 'banners' | 'whyrondo' | 'contact') => {
    setActiveTab(tab);
    setIsEditing(false);

    if (tab === 'pages') {
      handlePageSelect(selectedPage);
    }
  };

  const handlePageSelect = (page: 'terms' | 'privacy' | 'about' | 'faq' | 'how-we-work') => {
    setSelectedPage(page);
    setIsEditing(false);
    setHowWeWorkEditorMode('visual');
    setError(null);
    setSuccess(null);
    // Reset about image state when switching pages
    setAboutImageFile(null);
    setAboutImageError(null);
    setAboutImageSuccess(null);

    // Content will be set via useEffect when selectedPage changes
  };

  const handleEditToggle = () => {
    if (!isEditing && currentPage) {
      setCurrentContent(currentPage.content);
      setHowWeWorkEditorMode('visual');
    }
    setIsEditing(!isEditing);
  };

  const handleEditorChange = (content: string) => {
    setCurrentContent(content);
  };

  const handleSaveContent = async () => {
    if (!currentPage) return;

    setSaving(true);
    setError(null);
    setSuccess(null);

    try {
      // Sanitize HTML content before saving
      const htmlContent = sanitizeHtml(currentContent);

      const result = await staticPagesService.updatePage(currentPage.id, {
        content: htmlContent
      });

      if (result.success) {
        setSuccess('Content saved successfully!');
        setIsEditing(false);

        // Update the current page in state
        if (result.data) {
          const updatedPage = result.data as StaticPage;
          setCurrentPage(updatedPage);
          setCurrentContent(updatedPage.content); // Set HTML content for preview
          setStaticPages(prev =>
            prev.map(page => page.id === updatedPage.id ? updatedPage : page)
          );
        }

        // Hide success message after 3 seconds
        setTimeout(() => setSuccess(null), 3000);
      } else {
        setError(result.error || 'Failed to save content');
      }
    } catch (err) {
      setError('Failed to save content');
      console.error('Error saving content:', err);
    } finally {
      setSaving(false);
    }
  };

  const handleAboutImageUpload = async () => {
    if (!currentPage || !aboutImageFile) return;

    setAboutImageUploading(true);
    setAboutImageError(null);
    setAboutImageSuccess(null);

    try {
      const result = await staticPagesService.uploadPageImage(currentPage.id, aboutImageFile);

      if (result.success && result.image_url) {
        setAboutImageSuccess('Image uploaded successfully!');
        setAboutImageFile(null);
        // Update current page state with new image_url
        const updatedPage = { ...currentPage, image_url: result.image_url };
        setCurrentPage(updatedPage);
        setStaticPages(prev =>
          prev.map(p => p.id === updatedPage.id ? updatedPage : p)
        );
        setTimeout(() => setAboutImageSuccess(null), 3000);
      } else {
        setAboutImageError(result.error || 'Failed to upload image');
      }
    } catch (err) {
      setAboutImageError('Failed to upload image');
      console.error('Error uploading about page image:', err);
    } finally {
      setAboutImageUploading(false);
    }
  };

  return (
    <div className={styles.contentContainer}>
      <h1 className={styles.pageTitle}>Content Management</h1>

      <div className={styles.tabsContainer}>
        <button
          className={`${styles.tabButton} ${activeTab === 'pages' ? styles.activeTab : ''}`}
          onClick={() => handleTabChange('pages')}
        >
          <File size={18} />
          <span>Pages</span>
        </button>
        <button
          className={`${styles.tabButton} ${activeTab === 'banners' ? styles.activeTab : ''}`}
          onClick={() => handleTabChange('banners')}
        >
          <Image size={18} />
          <span>Banners & Promotions</span>
        </button>
        <button
          className={`${styles.tabButton} ${activeTab === 'whyrondo' ? styles.activeTab : ''}`}
          onClick={() => handleTabChange('whyrondo')}
        >
          <AlertCircle size={18} />
          <span>Why Rondo Sports</span>
        </button>
        <button
          className={`${styles.tabButton} ${activeTab === 'contact' ? styles.activeTab : ''}`}
          onClick={() => handleTabChange('contact')}
        >
          <Phone size={18} />
          <span>Contact Page</span>
        </button>
      </div>

      {activeTab === 'pages' ? (
        <div className={styles.pagesContent}>
          {/* ... existing pages sidebar ... */}
          <div className={styles.pagesSidebar}>
            <h2 className={styles.sidebarTitle}>Static Pages</h2>
            {loading ? (
              <div className={styles.loadingContainer}>
                <Loader size={20} className={styles.spinner} />
                <span>Loading pages...</span>
              </div>
            ) : (
              <div className={styles.pagesList}>
                <button
                  className={`${styles.pageItem} ${selectedPage === 'terms' ? styles.activePage : ''}`}
                  onClick={() => handlePageSelect('terms')}
                >
                  Terms & Conditions
                </button>
                <button
                  className={`${styles.pageItem} ${selectedPage === 'privacy' ? styles.activePage : ''}`}
                  onClick={() => handlePageSelect('privacy')}
                >
                  Privacy Policy
                </button>
                <button
                  className={`${styles.pageItem} ${selectedPage === 'about' ? styles.activePage : ''}`}
                  onClick={() => handlePageSelect('about')}
                >
                  About Us
                </button>
                <button
                  className={`${styles.pageItem} ${selectedPage === 'faq' ? styles.activePage : ''}`}
                  onClick={() => handlePageSelect('faq')}
                >
                  FAQ - Frequently Asked Questions
                </button>
                <button
                  className={`${styles.pageItem} ${selectedPage === 'how-we-work' ? styles.activePage : ''}`}
                  onClick={() => handlePageSelect('how-we-work')}
                >
                  How We Work
                </button>
              </div>
            )}
          </div>

          <div className={styles.pageContentSection}>
            {/* ... code ... */}
            {error && (
              <div className={styles.errorMessage}>
                <AlertCircle size={16} />
                <span>{error}</span>
              </div>
            )}

            {success && (
              <div className={styles.successMessage}>
                <span>✅ {success}</span>
              </div>
            )}

            <div className={styles.contentHeader}>
              <h2 className={styles.contentTitle}>
                {currentPage ? currentPage.title : (
                  selectedPage === 'terms' ? 'Terms & Conditions' :
                  selectedPage === 'privacy' ? 'Privacy Policy' :
                  selectedPage === 'about' ? 'About Us' :
                  selectedPage === 'faq' ? 'FAQ - Frequently Asked Questions' :
                    'How We Work'
                )}
              </h2>
              <button
                className={isEditing ? styles.saveButton : styles.editButton}
                onClick={isEditing ? handleSaveContent : handleEditToggle}
                disabled={saving || loading || !currentPage}
              >
                {saving ? (
                  <>
                    <Loader size={16} className={styles.spinner} /> Saving...
                  </>
                ) : isEditing ? (
                  <>
                    <Save size={16} /> Save
                  </>
                ) : (
                  <>
                    <Edit size={16} /> Edit
                  </>
                )}
              </button>
            </div>

            <div className={styles.editorContainer}>
              {loading ? (
                <div className={styles.loadingContent}>
                  <Loader size={24} className={styles.spinner} />
                  <span>Loading content...</span>
                </div>
              ) : isEditing ? (
                selectedPage === 'how-we-work' ? (
                  <div className={styles.htmlEditorContainer}>
                    <div className={styles.hwwEditorModes} role="group" aria-label="Editor mode">
                      <button
                        type="button"
                        className={howWeWorkEditorMode === 'visual' ? styles.hwwEditorModeActive : ''}
                        aria-pressed={howWeWorkEditorMode === 'visual'}
                        onClick={() => setHowWeWorkEditorMode('visual')}
                      >
                        Visual editor
                      </button>
                      <button
                        type="button"
                        className={howWeWorkEditorMode === 'html' ? styles.hwwEditorModeActive : ''}
                        aria-pressed={howWeWorkEditorMode === 'html'}
                        onClick={() => setHowWeWorkEditorMode('html')}
                      >
                        HTML source
                      </button>
                    </div>
                    {howWeWorkEditorMode === 'visual' ? (
                      <>
                        <p className={styles.htmlEditorHint}>
                          Click and edit text directly. Use HTML source to change links or page markup.
                        </p>
                        <HowWeWorkVisualEditor
                          key="how-we-work-visual"
                          content={currentContent}
                          onChange={handleEditorChange}
                        />
                      </>
                    ) : (
                      <>
                        <label className={styles.htmlEditorLabel} htmlFor="how-we-work-html">
                          Page content (HTML)
                        </label>
                        <p className={styles.htmlEditorHint}>
                          Keep the existing class names to preserve the supplied responsive design.
                        </p>
                        <textarea
                          id="how-we-work-html"
                          className={styles.htmlEditor}
                          value={currentContent}
                          onChange={(event) => handleEditorChange(event.target.value)}
                          spellCheck={false}
                        />
                      </>
                    )}
                  </div>
                ) : (
                  <div className={styles.wysiwygContainer}>
                    <RichTextEditor
                      key={`editor-${selectedPage}`}
                      content={currentContent || ''}
                      onChange={handleEditorChange}
                      placeholder="Start editing page content..."
                      height={450}
                      mode="full"
                    />
                  </div>
                )
              ) : (
                <div
                  className={`${styles.contentPreview} ${selectedPage === 'privacy' ? styles.privacyContent : ''} ${selectedPage === 'how-we-work' ? `${styles.hwwPagePreview} ${howWeWorkStyles.page}` : ''}`}
                  dangerouslySetInnerHTML={{ __html: currentContent || '<p>No content available.</p>' }}
                />
              )}
            </div>

            {selectedPage === 'about' && !loading && (
              <div className={styles.imageUploadSection}>
                <h3 className={styles.imageUploadTitle}>
                  <Image size={18} />
                  About Us Page Image
                </h3>

                {currentPage?.image_url && (
                  <div className={styles.currentImagePreview}>
                    <p className={styles.currentImageLabel}>Current image:</p>
                    <img
                      src={currentPage.image_url}
                      alt="About Us page image"
                      className={styles.currentImageThumb}
                    />
                  </div>
                )}

                <BannerImageUpload
                  key={currentPage?.image_url || 'no-image'}
                  currentImageUrl={undefined}
                  onImageChange={(file) => {
                    setAboutImageFile(file);
                    setAboutImageError(null);
                    setAboutImageSuccess(null);
                  }}
                  maxSizeMessage="Maximum file size: 10MB."
                  dimensionHint="1200×800px"
                />

                {aboutImageError && (
                  <div className={styles.errorMessage}>
                    <AlertCircle size={16} />
                    <span>{aboutImageError}</span>
                  </div>
                )}

                {aboutImageSuccess && (
                  <div className={styles.successMessage}>
                    <span>✅ {aboutImageSuccess}</span>
                  </div>
                )}

                <button
                  className={styles.saveButton}
                  onClick={handleAboutImageUpload}
                  disabled={!aboutImageFile || aboutImageUploading}
                >
                  {aboutImageUploading ? (
                    <>
                      <Loader size={16} className={styles.spinner} /> Uploading...
                    </>
                  ) : (
                    <>
                      <Save size={16} /> Upload Image
                    </>
                  )}
                </button>
              </div>
            )}
          </div>
        </div>
      ) : activeTab === 'banners' ? (
        <BannerList />
      ) : activeTab === 'contact' ? (
        <ContactPageManager />
      ) : (
        <WhyRondoManager />
      )}
    </div>
  );
};

export default Content;
