package worker;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import redis.clients.jedis.Jedis;

/**
 * Worker: takes votes from the Redis queue and stores them in PostgreSQL.
 * Stand-in written for this portfolio copy (the school-provided application
 * code is not published). One row per voter: a new vote replaces the old one.
 */
public final class Worker {
    private static final String QUEUE = "votes";
    private static final Pattern FIELD = Pattern.compile("\"(voter_id|vote)\"\\s*:\\s*\"([^\"]*)\"");

    private Worker() { }

    public static void main(String[] args) throws InterruptedException {
        String redisHost = env("REDIS_HOST", "localhost");
        String url = "jdbc:postgresql://" + env("POSTGRES_HOST", "localhost") + ":"
                + env("POSTGRES_PORT", "5432") + "/" + env("POSTGRES_DB", "votes");
        String user = env("POSTGRES_USER", "postgres");
        String password = env("POSTGRES_PASSWORD", "");

        while (true) {
            try (Jedis redis = new Jedis(redisHost, 6379);
                 Connection db = DriverManager.getConnection(url, user, password)) {
                System.out.println("Connected to Redis and PostgreSQL, waiting for votes");
                PreparedStatement upsert = db.prepareStatement(
                        "INSERT INTO votes (id, vote) VALUES (?, ?) "
                        + "ON CONFLICT (id) DO UPDATE SET vote = EXCLUDED.vote");
                while (true) {
                    List<String> item = redis.blpop(0, QUEUE);
                    String voter = null;
                    String vote = null;
                    Matcher m = FIELD.matcher(item.get(1));
                    while (m.find()) {
                        if (m.group(1).equals("voter_id")) {
                            voter = m.group(2);
                        } else {
                            vote = m.group(2);
                        }
                    }
                    if (voter == null || vote == null) {
                        System.err.println("Ignoring malformed message: " + item.get(1));
                        continue;
                    }
                    upsert.setString(1, voter);
                    upsert.setString(2, vote);
                    upsert.executeUpdate();
                    System.out.println("Stored vote " + vote + " for voter " + voter);
                }
            } catch (SQLException | RuntimeException e) {
                // Redis or PostgreSQL not ready yet, or connection lost: retry.
                System.err.println("Waiting for Redis/PostgreSQL: " + e.getMessage());
                Thread.sleep(1000);
            }
        }
    }

    private static String env(String name, String fallback) {
        String value = System.getenv(name);
        return value == null || value.isEmpty() ? fallback : value;
    }
}
