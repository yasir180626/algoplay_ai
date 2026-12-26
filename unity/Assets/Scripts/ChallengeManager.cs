using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Events;

public class ChallengeManager : MonoBehaviour
{
    [Serializable]
    private sealed class CheckpointPayload
    {
        public string type = "checkpoint";
        public int level;
        public string id;
        public int count;
        public int target;
    }

    [Serializable]
    private sealed class ChallengeResult
    {
        public int level;
        public bool passed;
        public int score;
    }

    public static ChallengeManager Instance { get; private set; }

    public int currentLevel = 1;
    public int requiredCheckpoints = 3;

    [SerializeField] private UnityEvent<bool, int> onChallengeCompleted;

    private readonly HashSet<string> reachedCheckpointIds = new HashSet<string>();
    private int checkpointsReached;

    private void Awake()
    {
        if (Instance != null && Instance != this)
        {
            Destroy(gameObject);
            return;
        }

        Instance = this;
        DontDestroyOnLoad(gameObject);
    }

    private void OnDestroy()
    {
        if (Instance == this)
        {
            Instance = null;
        }
    }

    public void StartLevel(string levelString)
    {
        if (!int.TryParse(levelString, out int level) || level < 1)
        {
            Debug.LogError("ChallengeManager received an invalid level: " + levelString);
            return;
        }

        currentLevel = level;
        checkpointsReached = 0;
        reachedCheckpointIds.Clear();
    }

    public void OnCheckpointReached(string checkpointId)
    {
        if (string.IsNullOrWhiteSpace(checkpointId) ||
            !reachedCheckpointIds.Add(checkpointId))
        {
            return;
        }

        checkpointsReached++;
        SendToFlutter(JsonUtility.ToJson(new CheckpointPayload
        {
            level = currentLevel,
            id = checkpointId,
            count = checkpointsReached,
            target = requiredCheckpoints
        }));
    }

    public void CompleteChallenge(string jsonResult)
    {
        if (string.IsNullOrWhiteSpace(jsonResult))
        {
            Debug.LogError("Challenge result from Flutter is empty.");
            return;
        }

        ChallengeResult result = JsonUtility.FromJson<ChallengeResult>(jsonResult);
        if (result == null ||
            result.level != currentLevel ||
            result.score < 0 ||
            result.score > 100)
        {
            Debug.LogError("Challenge result does not match the active level.");
            return;
        }

        onChallengeCompleted?.Invoke(result.passed, result.score);
    }

    private void SendToFlutter(string message)
    {
        if (GameManager.Instance == null)
        {
            Debug.LogError("GameManager is required for the Flutter challenge bridge.");
            return;
        }

        GameManager.Instance.SendChallengeEventToFlutter(message);
    }
}
