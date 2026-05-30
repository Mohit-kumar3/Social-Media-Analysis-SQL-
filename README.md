# 📸 Meta Marketing Analytics: Instagram User Engagement & Retention

## 📌 Project Overview
You are a Data Analyst at **Meta** collaborating directly with the **Marketing Team**. The primary objective of this project is to leverage Instagram's user data to develop highly targeted marketing strategies. By writing advanced SQL queries, this project uncovers actionable insights to drive **user engagement, long-term retention, and user acquisition**.

---

## 🎯 Business Objectives & Key Questions
The marketing team needs data-backed answers to the following core pillars:

1. **User Engagement:** Identify the most active users, peak activity times, and content trends (hashtags, likes, comments) to boost daily active usage.
2. **User Retention:** Analyze user activity drop-offs, inactive accounts for re-engagement campaigns, and patterns among long-term loyal users.
3. **User Acquisition:** Determine optimal timing for ad campaigns, identify organic growth loops, and find influential users who can act as brand ambassadors.

---

## 🛠️ Tech Stack & Database Environment
* **Language:** SQL (Structured Query Language)
* **Concepts Used:** Subqueries, Joins, Aggregations, Grouping, Filtering, Date/Time Manipulation, and Conditional Logic (`CASE` statements).
* **Optimization:** Designed to run efficiently without modern window functions to ensure backward compatibility with standard/older SQL database engines.

---

## 🗂️ Database Schema
The analysis is built upon a relational database containing the following core entities:
* `users`: Demographics, registration dates, and account details.
* `photos`/`videos`: Content creation data.
* `comments`: User interactions on posts.
* `likes`: Engagement metrics mapping users to content.
* `follows`: Network graphs capturing user-to-user relationships.
* `tags`/`photo_tags`: Hashtag usage for trend analysis.

---

## 🚀 Key Queries & Business Insights

### 1. Identifying Inactive Users (Retention & Re-engagement)
* **Objective:** Find users who have never posted a photo to target them with an email/push notification re-engagement campaign.
* **SQL Approach:** Uses a `LEFT JOIN` to isolate users with a `NULL` post history.
```sql
SELECT u.id, u.username 
FROM users u
LEFT JOIN photos p ON u.id = p.user_id
WHERE p.id IS NULL;
