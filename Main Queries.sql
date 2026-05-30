/* OBJECTIVE QUESTIONS */

-- 1.	Are there any tables with duplicate or missing null values? If so, how would you handle them?

--  a. checking null 
use ig_clone;
SELECT 
	SUM(username IS NULL) AS users_username_null,
    SUM(created_at IS NULL) AS users_created_at_null
FROM users;

-- b. checking duplicates
SELECT 
	image_url,
    user_id,
    COUNT(*) AS cnt
FROM photos
GROUP BY image_url, user_id
HAVING cnt > 1;

-- 2. What is the distribution of user activity levels (e.g., number of posts, likes, comments) across the user base?

SELECT 
  u.id,
  u.username,
  COALESCE(p.post_count,0) AS posts,
  COALESCE(l.likes_given,0) AS likes_given,
  COALESCE(c.comments_made,0) AS comments_made
FROM users u
LEFT JOIN (
  SELECT user_id, COUNT(*) AS post_count FROM photos GROUP BY user_id
) p ON u.id = p.user_id
LEFT JOIN (
  SELECT user_id, COUNT(*) AS likes_given FROM likes GROUP BY user_id
) l ON u.id = l.user_id
LEFT JOIN (
  SELECT user_id, COUNT(*) AS comments_made FROM comments GROUP BY user_id
) c ON u.id = c.user_id;

-- 3. Calculate the average number of tags per post (photo_tags and photos tables)

SELECT AVG(tag_count) AS avg_tags_per_post FROM (
  SELECT p.id, COUNT(pt.tag_id) AS tag_count
  FROM photos p
  LEFT JOIN photo_tags pt ON p.id = pt.photo_id
  GROUP BY p.id
) t;

-- 4. Identify the top users with the highest engagement rates (likes, comments) on their posts and rank them.

SELECT
  u.id, u.username,
  COALESCE(SUM(pl.likes_count),0) AS likes_received,
  COALESCE(SUM(pc.comments_count),0) AS comments_received,
  COALESCE(SUM(pl.likes_count) + SUM(pc.comments_count),0) AS total_engagement,
  COALESCE(SUM(pl.likes_count) + SUM(pc.comments_count),0) / NULLIF(COUNT(p.id),0) AS engagement_per_post
FROM users u
LEFT JOIN photos p ON p.user_id = u.id
LEFT JOIN (
  SELECT photo_id, COUNT(*) AS likes_count FROM likes GROUP BY photo_id
) pl ON pl.photo_id = p.id
LEFT JOIN (
  SELECT photo_id, COUNT(*) AS comments_count FROM comments GROUP BY photo_id
) pc ON pc.photo_id = p.id
GROUP BY u.id
ORDER BY engagement_per_post DESC
LIMIT 5;

-- 5.Which users have the highest number of followers and followings?

-- followers count
SELECT u.id, u.username, COUNT(f.follower_id) AS followers_count
FROM users u
LEFT JOIN follows f ON f.followee_id = u.id
GROUP BY u.id
ORDER BY followers_count DESC
LIMIT 50;

-- following count (how many people a user follows)
SELECT u.id, u.username, COUNT(f.followee_id) AS following_count
FROM users u
LEFT JOIN follows f ON f.follower_id = u.id
GROUP BY u.id
ORDER BY following_count DESC
LIMIT 100;

-- 6. Calculate the average engagement rate (likes, comments) per post for each user.

	-- avg engagement (likes + comments) per post, per user
SELECT
  u.id,
  u.username,
  COALESCE(user_stats.total_likes, 0)   AS total_likes,
  COALESCE(user_stats.total_comments,0) AS total_comments,
  (COALESCE(user_stats.total_likes,0) + COALESCE(user_stats.total_comments,0)) AS total_engagement,
  COALESCE(user_stats.total_posts,0)    AS total_posts,
  -- avoid division by zero; produce decimal with 4 digits
CASE
    WHEN COALESCE(user_stats.total_posts,0) = 0 THEN 0
    ELSE ROUND(
      (COALESCE(user_stats.total_likes,0) + COALESCE(user_stats.total_comments,0))
      / user_stats.total_posts
    , 4)
  END AS avg_engagement_per_post
FROM users u
LEFT JOIN (
  /* Aggregate likes and comments at the photo level, then roll up per user */
  SELECT
    ph.user_id,
    COUNT(ph.id) AS total_posts,
    COALESCE(SUM(lp.likes_count), 0)     AS total_likes,
    COALESCE(SUM(cp.comments_count), 0)  AS total_comments
  FROM photos ph
  LEFT JOIN (
    SELECT photo_id, COUNT(*) AS likes_count
    FROM likes
    GROUP BY photo_id
  ) lp ON lp.photo_id = ph.id
  LEFT JOIN (
    SELECT photo_id, COUNT(*) AS comments_count
    FROM comments
    GROUP BY photo_id
  ) cp ON cp.photo_id = ph.id
  GROUP BY ph.user_id
) AS user_stats ON user_stats.user_id = u.id
ORDER BY u.id;

-- 7.	Get the list of users who have never liked any post (users and likes tables)
            
use ig_clone;
SELECT u.id, u.username
FROM users u
LEFT JOIN likes l ON l.user_id = u.id
WHERE l.user_id IS NULL;

-- 8.	How can you leverage user-generated content (posts, hashtags, photo tags) to create more personalized and engaging ad campaigns?

-- Top hashtags ranked by total likes and average likes per post
use ig_clone;
WITH tag_stats AS (
  SELECT 
    t.tag_name,
    COUNT(DISTINCT pt.photo_id) AS total_posts_with_tag,
    COUNT(l.photo_id) AS total_likes_on_tagged_posts
  FROM tags t
  JOIN photo_tags pt ON t.id = pt.tag_id
  JOIN photos p ON pt.photo_id = p.id
  LEFT JOIN likes l ON l.photo_id = p.id
  GROUP BY t.tag_name
)
SELECT 
  tag_name,
  total_posts_with_tag,
  total_likes_on_tagged_posts,
  ROUND(total_likes_on_tagged_posts / total_posts_with_tag, 2) AS avg_likes_per_post
FROM tag_stats
ORDER BY avg_likes_per_post DESC
LIMIT 20;

-- 9.	Are there any correlations between user activity levels and specific content types (e.g., photos, videos, reels)? How can this information guide content creation and curation strategies?

use ig_clone;
SELECT 
  u.id AS user_id,
  u.username,
  COUNT(DISTINCT p.id) AS total_posts,
  COUNT(DISTINCT l.photo_id) AS total_likes_received,
  COUNT(DISTINCT c.id) AS total_comments_received,
  ROUND((COUNT(DISTINCT l.photo_id) + COUNT(DISTINCT c.id)) / COUNT(DISTINCT p.id), 2) AS avg_engagement_per_post
FROM users u
LEFT JOIN photos p ON p.user_id = u.id
LEFT JOIN likes l ON l.photo_id = p.id
LEFT JOIN comments c ON c.photo_id = p.id
GROUP BY u.id
HAVING COUNT(DISTINCT p.id) > 0
ORDER BY avg_engagement_per_post DESC;

-- 10.	Calculate the total number of likes, comments, and photo tags for each user.

use ig_clone;
SELECT
  u.id, u.username,
  COALESCE(posts_count,0) AS posts_count,
  COALESCE(likes_received,0) AS likes_received,
  COALESCE(comments_received,0) AS comments_received,
  COALESCE(tags_count,0) AS tags_count
FROM users u
LEFT JOIN (
  SELECT user_id, COUNT(*) AS posts_count FROM photos GROUP BY user_id
) p ON p.user_id = u.id
LEFT JOIN (
  SELECT ph.user_id, COUNT(*) AS likes_received
  FROM photos ph
  JOIN likes l ON l.photo_id = ph.id
  GROUP BY ph.user_id
) lr ON lr.user_id = u.id
LEFT JOIN (
  SELECT ph.user_id, COUNT(*) AS comments_received
  FROM photos ph JOIN comments c ON c.photo_id = ph.id
  GROUP BY ph.user_id
) cr ON cr.user_id = u.id
LEFT JOIN (
  SELECT ph.user_id, COUNT(*) AS tags_count
  FROM photos ph JOIN photo_tags pt ON pt.photo_id = ph.id
  GROUP BY ph.user_id
) tr ON tr.user_id = u.id;

-- 11.	Rank users based on their total engagement (likes, comments, shares) over a month.

USE ig_clone;

-- Month with engagement
SET @start_date := '2026-05-01';
SET @next_month := '2026-06-01';

WITH
likes_per_photo AS (
  SELECT photo_id, COUNT(*) AS likes_count
  FROM likes
  WHERE created_at >= @start_date AND created_at < @next_month
  GROUP BY photo_id
),
comments_per_photo AS (
  SELECT photo_id, COUNT(*) AS comments_count
  FROM comments
  WHERE created_at >= @start_date AND created_at < @next_month
  GROUP BY photo_id
),
photo_owner_engagement AS (
  SELECT
    p.id AS photo_id,
    p.user_id AS photo_owner_user_id,
    COALESCE(lp.likes_count, 0) AS likes_count,
    COALESCE(cp.comments_count, 0) AS comments_count,
    COALESCE(lp.likes_count, 0) + COALESCE(cp.comments_count, 0) AS total_engagement
  FROM photos p
  LEFT JOIN likes_per_photo lp    ON lp.photo_id = p.id
  LEFT JOIN comments_per_photo cp ON cp.photo_id = p.id
  WHERE COALESCE(lp.likes_count, 0) + COALESCE(cp.comments_count, 0) > 0
)
SELECT
  u.id,
  u.username,
  COALESCE(SUM(poe.likes_count),0) AS total_likes,
  COALESCE(SUM(poe.comments_count),0) AS total_comments,
  COALESCE(SUM(poe.total_engagement),0) AS total_engagement,
  DENSE_RANK() OVER (ORDER BY COALESCE(SUM(poe.total_engagement),0) DESC) AS engagement_rank
FROM users u
LEFT JOIN photo_owner_engagement poe ON poe.photo_owner_user_id = u.id
GROUP BY u.id, u.username
ORDER BY engagement_rank, total_engagement DESC, u.id;

-- 12.	Retrieve the hashtags that have been used in posts with the highest average number of likes. Use a CTE to calculate the average likes for each hashtag first.

  use ig_clone;
  WITH hashtag_avg_likes AS (
  SELECT t.id AS tag_id, t.tag_name, AVG(photo_likes.count_likes) AS avg_likes
  FROM tags t
  JOIN photo_tags pt ON pt.tag_id = t.id
  JOIN (
    SELECT photo_id, COUNT(*) AS count_likes FROM likes GROUP BY photo_id
  ) photo_likes ON photo_likes.photo_id = pt.photo_id
  GROUP BY t.id, t.tag_name
)
SELECT * FROM hashtag_avg_likes
ORDER BY avg_likes DESC
LIMIT 20;

-- 13.	Retrieve the users who have started following someone after being followed by that person

SELECT DISTINCT u.username AS user_who_followed_back
FROM follows f1
JOIN follows f2 
    ON f1.follower_id = f2.followee_id 
    AND f1.follower_id = f2.follower_id
JOIN users u 
    ON u.id = f1.follower_id;


/* SUBJECTIVE QUESTIONS */

-- 1. Based on user engagement and activity levels, which users would you consider the most loyal or valuable? How would you reward or incentivize these users?

use ig_clone;
SELECT 
    u.id AS user_id,
    u.username,
    COALESCE(post_stats.total_posts, 0) AS total_posts,
    COALESCE(likes_given.likes_given, 0) AS total_likes_given,
    COALESCE(comments_made.comments_made, 0) AS total_comments_made,
    COALESCE(engagement.total_likes_received, 0) AS total_likes_received,
    COALESCE(engagement.total_comments_received, 0) AS total_comments_received,
    (COALESCE(engagement.total_likes_received, 0) + COALESCE(engagement.total_comments_received, 0)) AS total_engagement,
    ROUND(
        (COALESCE(engagement.total_likes_received, 0) + COALESCE(engagement.total_comments_received, 0)) /
        NULLIF(COALESCE(post_stats.total_posts, 0), 0), 2
    ) AS avg_engagement_per_post,
    RANK() OVER (ORDER BY 
        (COALESCE(engagement.total_likes_received, 0) + COALESCE(engagement.total_comments_received, 0)) DESC
    ) AS engagement_rank
FROM users u
LEFT JOIN (
    SELECT user_id, COUNT(*) AS total_posts
    FROM photos
    GROUP BY user_id
) AS post_stats ON u.id = post_stats.user_id
LEFT JOIN (
    SELECT user_id, COUNT(*) AS likes_given
    FROM likes
    GROUP BY user_id
) AS likes_given ON u.id = likes_given.user_id
LEFT JOIN (
    SELECT user_id, COUNT(*) AS comments_made
    FROM comments
    GROUP BY user_id
) AS comments_made ON u.id = comments_made.user_id
LEFT JOIN (
    SELECT 
        p.user_id,
        COUNT(l.photo_id) AS total_likes_received,
        COUNT(c.id) AS total_comments_received
    FROM photos p
    LEFT JOIN likes l ON p.id = l.photo_id
    LEFT JOIN comments c ON p.id = c.photo_id
    GROUP BY p.user_id
) AS engagement ON u.id = engagement.user_id
ORDER BY total_engagement DESC;

-- 2. For inactive users, what strategies would you recommend to re-engage them and encourage them to start posting or engaging again?

use ig_clone;
SELECT 
  u.id, u.username
FROM users u
LEFT JOIN photos p ON p.user_id = u.id
LEFT JOIN likes l ON l.user_id = u.id
LEFT JOIN comments c ON c.user_id = u.id
WHERE p.user_id IS NULL 
  AND l.user_id IS NULL 
  AND c.user_id IS NULL;

-- 3. Which hashtags or content topics have the highest engagement rates? How can this information guide content strategy and ad campaigns?

use ig_clone;
WITH tag_stats AS (
  SELECT 
    t.tag_name,
    COUNT(DISTINCT pt.photo_id) AS total_posts_with_tag,
    COUNT(l.photo_id) AS total_likes_on_tagged_posts
  FROM tags t
  JOIN photo_tags pt ON t.id = pt.tag_id
  JOIN photos p ON pt.photo_id = p.id
  LEFT JOIN likes l ON l.photo_id = p.id
  GROUP BY t.tag_name
)
SELECT 
  tag_name,
  total_posts_with_tag,
  total_likes_on_tagged_posts,
  ROUND(total_likes_on_tagged_posts / total_posts_with_tag, 2) AS avg_likes_per_post
FROM tag_stats
ORDER BY avg_likes_per_post DESC
LIMIT 20;

-- 4.	Are there any patterns or trends in user engagement based on demographics (age, location, gender) or posting times? How can these insights inform targeted marketing campaigns?

use ig_clone;
SELECT 
  DAYNAME(p.created_dat) AS post_day,
  HOUR(p.created_dat) AS post_hour,
  COUNT(l.photo_id) AS total_likes,
  COUNT(c.id) AS total_comments,
  (COUNT(l.photo_id) + COUNT(c.id)) AS total_engagement
FROM photos p
LEFT JOIN likes l ON p.id = l.photo_id
LEFT JOIN comments c ON p.id = c.photo_id
GROUP BY post_day, post_hour
ORDER BY total_engagement DESC;

-- 5.	Based on follower counts and engagement rates, which users would be ideal candidates for influencer marketing campaigns? How would you approach and collaborate with these influencers?

use ig_clone;
SELECT 
    u.id AS user_id,
    u.username,
    COALESCE(follow_stats.follower_count, 0) AS follower_count,
    COUNT(DISTINCT p.id) AS total_posts,
    COALESCE(COUNT(l.photo_id), 0) AS total_likes,
    COALESCE(COUNT(c.id), 0) AS total_comments,
    (COUNT(l.photo_id) + COUNT(c.id)) AS total_engagement,
    ROUND(
        ((COUNT(l.photo_id) + COUNT(c.id)) / NULLIF(COUNT(DISTINCT p.id), 0)) * 100, 2
    ) AS engagement_rate,
    RANK() OVER (
        ORDER BY 
            ((COUNT(l.photo_id) + COUNT(c.id)) / NULLIF(COUNT(DISTINCT p.id), 0)) DESC
    ) AS influencer_rank
FROM users u
LEFT JOIN photos p ON u.id = p.user_id
LEFT JOIN likes l ON l.photo_id = p.id
LEFT JOIN comments c ON c.photo_id = p.id
LEFT JOIN (
    SELECT 
        followee_id AS user_id, 
        COUNT(follower_id) AS follower_count
    FROM follows
    GROUP BY followee_id
) AS follow_stats ON u.id = follow_stats.user_id
GROUP BY u.id
ORDER BY engagement_rate DESC, follower_count DESC
LIMIT 10;

-- 6.	Based on user behavior and engagement data, how would you segment the user base for targeted marketing campaigns or personalized recommendations?

use ig_clone;
WITH like_count AS (
  SELECT p.user_id, COUNT(*) AS total_likes
  FROM photos p
  JOIN likes l ON p.id = l.photo_id
  GROUP BY p.user_id
),
comment_count AS (
  SELECT p.user_id, COUNT(*) AS total_comments
  FROM photos p
  JOIN comments c ON p.id = c.photo_id
  GROUP BY p.user_id
)
SELECT 
  u.id AS user_id,
  u.username,
  COUNT(p.id) AS total_posts,
  COALESCE(like_count.total_likes, 0) AS total_likes,
  COALESCE(comment_count.total_comments, 0) AS total_comments,
  (COALESCE(like_count.total_likes, 0) + COALESCE(comment_count.total_comments, 0)) AS total_engagement,
  ROUND(
    (COALESCE(like_count.total_likes, 0) + COALESCE(comment_count.total_comments, 0)) / 
    NULLIF(COUNT(p.id), 0), 2
  ) AS avg_engagement_per_post,
  CASE
    WHEN ((COALESCE(like_count.total_likes, 0) + COALESCE(comment_count.total_comments, 0)) / NULLIF(COUNT(p.id), 0)) > 70 THEN 'Power Creator'
    WHEN ((COALESCE(like_count.total_likes, 0) + COALESCE(comment_count.total_comments, 0)) / NULLIF(COUNT(p.id), 0)) BETWEEN 40 AND 70 THEN 'Active Engager'
    WHEN ((COALESCE(like_count.total_likes, 0) + COALESCE(comment_count.total_comments, 0)) / NULLIF(COUNT(p.id), 0)) BETWEEN 1 AND 39 THEN 'Casual User'
    ELSE 'Dormant User'
  END AS user_segment
FROM users u
LEFT JOIN photos p ON p.user_id = u.id
LEFT JOIN like_count ON like_count.user_id = u.id
LEFT JOIN comment_count ON comment_count.user_id = u.id
GROUP BY u.id
ORDER BY avg_engagement_per_post DESC;

-- 8.	How can you use user activity data to identify potential brand ambassadors or advocates who could help promote Instagram's initiatives or events?

use ig_clone;
WITH like_count AS (
  SELECT p.user_id, COUNT(*) AS total_likes
  FROM photos p
  JOIN likes l ON p.id = l.photo_id
  GROUP BY p.user_id
),
comment_count AS (
  SELECT p.user_id, COUNT(*) AS total_comments
  FROM photos p
  JOIN comments c ON p.id = c.photo_id
  GROUP BY p.user_id
)
SELECT 
  u.id AS user_id,
  u.username,
  COUNT(p.id) AS total_posts,
  COALESCE(like_count.total_likes, 0) AS total_likes,
  COALESCE(comment_count.total_comments, 0) AS total_comments,
  ROUND(
    (COALESCE(like_count.total_likes, 0) + COALESCE(comment_count.total_comments, 0)) /
    NULLIF(COUNT(p.id), 0), 2
  ) AS avg_engagement_per_post,
  CASE
    WHEN ((COALESCE(like_count.total_likes, 0) + COALESCE(comment_count.total_comments, 0)) / NULLIF(COUNT(p.id), 0)) >= 60 
         AND COUNT(p.id) >= 3 THEN 'Potential Brand Ambassador'
    WHEN ((COALESCE(like_count.total_likes, 0) + COALESCE(comment_count.total_comments, 0)) / NULLIF(COUNT(p.id), 0)) BETWEEN 40 AND 59 THEN 'Active Engager'
    ELSE 'Regular User'
  END AS user_status
FROM users u
LEFT JOIN photos p ON p.user_id = u.id
LEFT JOIN like_count ON like_count.user_id = u.id
LEFT JOIN comment_count ON comment_count.user_id = u.id
GROUP BY u.id
ORDER BY avg_engagement_per_post DESC;

